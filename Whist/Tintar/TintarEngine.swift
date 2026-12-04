import Foundation

/// Țintar (Moară) — 24 de puncte pe trei pătrate legate la mijlocul laturilor, câte 9 piese de jucător.
/// Întâi se pun piesele, apoi se mută pe puncte vecine; cu trei piese rămase se poate sări oriunde.
/// Trei piese în linie fac un „țintar” și scot o piesă a adversarului. Pierde cine rămâne cu două piese
/// sau nu mai are nicio mutare.
///
/// Starea e o valoare simplă, fără legătură cu ecranul, ca robotul să poată căuta mutări pe copii ale ei.

enum TintarMove: Equatable {
    case place(Int)
    case move(Int, Int)
    case remove(Int)
}

enum TintarOutcome: Equatable {
    case ongoing
    case win(Int)
    case draw
}

struct TintarState: Equatable {
    /// -1 = liber, 0 și 1 = jucătorii. Punctele 0–7 sunt pătratul din afară, 8–15 cel din mijloc, 16–23 cel dinăuntru;
    /// în fiecare pătrat se numără din colțul stânga-sus, în sensul acelor de ceas (colțurile au indice par).
    var board = [Int](repeating: -1, count: 24)
    /// Piesele încă nepuse pe tablă.
    var hand = [9, 9]
    var turn = 0
    /// Jucătorul la rând tocmai a făcut un țintar și trebuie să ia o piesă.
    var mustRemove = false
    /// Mutări la rând fără nicio piesă luată (doar după ce s-au pus toate piesele).
    var quiet = 0
    /// Câte ture s-au jucat.
    var plies = 0

    static let quietLimit = 60

    static let adjacency: [[Int]] = (0..<24).map { p in
        let ring = p / 8, i = p % 8
        var out = [ring * 8 + (i + 1) % 8, ring * 8 + (i + 7) % 8]
        if i % 2 == 1 {
            if ring > 0 { out.append(p - 8) }
            if ring < 2 { out.append(p + 8) }
        }
        return out
    }

    static let mills: [[Int]] = {
        var out: [[Int]] = []
        for ring in 0..<3 {
            let b = ring * 8
            out += [[b, b + 1, b + 2], [b + 2, b + 3, b + 4], [b + 4, b + 5, b + 6], [b + 6, b + 7, b]]
        }
        for i in [1, 3, 5, 7] { out.append([i, i + 8, i + 16]) }
        return out
    }()

    /// Liniile din care face parte fiecare punct (câte două).
    static let millsAt: [[[Int]]] = (0..<24).map { p in mills.filter { $0.contains(p) } }

    // MARK: Întrebări

    func count(_ player: Int) -> Int { board.reduce(0) { $0 + ($1 == player ? 1 : 0) } }
    func total(_ player: Int) -> Int { count(player) + hand[player] }
    var placing: Bool { hand[turn] > 0 }
    func flying(_ player: Int) -> Bool { hand[player] == 0 && count(player) == 3 }

    func inMill(_ point: Int) -> Bool {
        let owner = board[point]
        guard owner >= 0 else { return false }
        return TintarState.millsAt[point].contains { line in line.allSatisfy { board[$0] == owner } }
    }

    /// Piesele adversarului care pot fi luate: cele din afara țintarelor; dacă toate sunt în țintare, oricare.
    func removable() -> [Int] {
        let opp = 1 - turn
        let pieces = board.indices.filter { board[$0] == opp }
        let free = pieces.filter { !inMill($0) }
        return free.isEmpty ? pieces : free
    }

    /// Unde poate ajunge piesa de pe `point` (a jucătorului care o deține).
    func destinations(from point: Int) -> [Int] {
        let owner = board[point]
        guard owner >= 0, hand[owner] == 0 else { return [] }
        if flying(owner) { return board.indices.filter { board[$0] == -1 } }
        return TintarState.adjacency[point].filter { board[$0] == -1 }
    }

    func legal() -> [TintarMove] {
        if mustRemove { return removable().map { .remove($0) } }
        if hand[turn] > 0 { return board.indices.filter { board[$0] == -1 }.map { .place($0) } }
        var out: [TintarMove] = []
        for p in board.indices where board[p] == turn {
            for d in destinations(from: p) { out.append(.move(p, d)) }
        }
        return out
    }

    var outcome: TintarOutcome {
        if mustRemove { return .ongoing }
        if hand[turn] == 0 {
            if count(turn) < 3 { return .win(1 - turn) }
            if !hasMove(turn) { return .win(1 - turn) }
            if hand[1 - turn] == 0, quiet >= TintarState.quietLimit { return .draw }
        }
        return .ongoing
    }

    private func hasMove(_ player: Int) -> Bool {
        if flying(player) { return board.contains(-1) }
        for p in board.indices where board[p] == player {
            if TintarState.adjacency[p].contains(where: { board[$0] == -1 }) { return true }
        }
        return false
    }

    // MARK: Mutări

    mutating func apply(_ move: TintarMove) {
        switch move {
        case .place(let p):
            board[p] = turn
            hand[turn] -= 1
            afterLanding(on: p)
        case .move(let from, let to):
            board[from] = -1
            board[to] = turn
            quiet += 1
            afterLanding(on: to)
        case .remove(let p):
            board[p] = -1
            mustRemove = false
            quiet = 0
            pass()
        }
    }

    private mutating func afterLanding(on point: Int) {
        if inMill(point), !removable().isEmpty {
            mustRemove = true
        } else {
            pass()
        }
    }

    private mutating func pass() {
        turn = 1 - turn
        plies += 1
    }
}

// MARK: - Robotul

enum TintarBot {
    /// Nivel 0: la întâmplare. Nivel 1: se uită o mutare înainte. Nivel 2: caută trei–patru mutări înainte.
    static func choose<G: RandomNumberGenerator>(_ state: TintarState, level: Int, using rng: inout G) -> TintarMove? {
        let moves = state.legal().shuffled(using: &rng)
        guard !moves.isEmpty, state.outcome == .ongoing else { return nil }
        if level <= 0 { return moves[0] }

        let me = state.turn
        let slow = state.hand[0] == 0 && state.hand[1] == 0 && !state.flying(0) && !state.flying(1)
        let depth = level == 1 ? 1 : (slow ? 4 : 3)
        var best = moves[0]
        var bestValue = -1_000_000
        for m in moves {
            var next = state
            next.apply(m)
            let v = search(next, depth: depth - (isRemove(m) ? 0 : 1), alpha: bestValue, beta: 1_000_000, me: me)
            if v > bestValue { bestValue = v; best = m }
        }
        return best
    }

    private static func isRemove(_ m: TintarMove) -> Bool {
        if case .remove = m { return true }
        return false
    }

    /// Minimax cu tăieri alfa-beta. Același jucător poate muta de două ori la rând (pune, apoi ia o piesă),
    /// așa că „maxim” sau „minim” se alege după cine e la mutare, nu prin alternare.
    private static func search(_ s: TintarState, depth: Int, alpha: Int, beta: Int, me: Int) -> Int {
        switch s.outcome {
        case .win(let w): return w == me ? 100_000 + depth : -100_000 - depth
        case .draw: return 0
        case .ongoing: break
        }
        if depth <= 0, !s.mustRemove { return evaluate(s, me) }
        var a = alpha, b = beta
        let maximizing = s.turn == me
        var best = maximizing ? -1_000_000 : 1_000_000
        for m in s.legal() {
            var next = s
            next.apply(m)
            let v = search(next, depth: isRemove(m) ? depth : depth - 1, alpha: a, beta: b, me: me)
            if maximizing {
                if v > best { best = v }
                if best > a { a = best }
            } else {
                if v < best { best = v }
                if best < b { b = best }
            }
            if a >= b { break }
        }
        return best
    }

    /// Cât de bună e poziția pentru `me`: piese, țintare închise, linii aproape închise, libertate de mișcare.
    static func evaluate(_ s: TintarState, _ me: Int) -> Int {
        let opp = 1 - me
        var closed = 0, almost = 0
        for line in TintarState.mills {
            var mine = 0, theirs = 0
            for p in line {
                if s.board[p] == me { mine += 1 } else if s.board[p] == opp { theirs += 1 }
            }
            if mine == 3 { closed += 1 } else if theirs == 3 { closed -= 1 }
            else if mine == 2, theirs == 0 { almost += 1 } else if theirs == 2, mine == 0 { almost -= 1 }
        }
        var mobility = 0
        for p in s.board.indices where s.board[p] >= 0 {
            let free = TintarState.adjacency[p].reduce(0) { $0 + (s.board[$1] == -1 ? 1 : 0) }
            mobility += s.board[p] == me ? free : -free
        }
        return 100 * (s.total(me) - s.total(opp)) + 12 * closed + 7 * almost + 3 * mobility
    }
}
