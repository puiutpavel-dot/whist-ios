import Foundation
import SwiftUI

/// Kems — strângi patru cărți de aceeași valoare și strigi „Kems!”.
///
/// Fiecare are 4 cărți în mână, iar pe masă stau 4 cărți cu fața în sus. La rândul tău iei de pe masă
/// câte cărți vrei și pui în loc tot atâtea din mână, sau spui pas. Când toți au spus pas, cele patru
/// cărți de pe masă se schimbă cu altele noi.
enum KemsRules {
    static let handSize = 4
    static let tableSize = 4
    static let maxPlayers = 6

    static func isKems(_ hand: [Card]) -> Bool {
        hand.count == handSize && Set(hand.map(\.rank)).count == 1
    }
}

enum KemsMove: Equatable {
    /// Cărțile date din mână și cele luate de pe masă (la fel de multe).
    case swap(give: [Card], take: [Card])
    case pass
}

struct KemsSettings {
    var players = 4
    var targetWins = 3
    var difficulty: MacaoDifficulty = .medium
    var speed = 1.0
}

struct KemsPlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    var hand: [Card] = []
    var roundsWon = 0
    /// Valoarea ultimei cărți luate de pe masă: o văd toți.
    var lastTaken: Int? = nil
}

struct KemsRoundRecord: Identifiable {
    let id: Int
    /// `nil`: runda s-a oprit fără câștigător.
    let winner: Int?
    let hands: [[Card]]
}

@MainActor
final class KemsEngine: ObservableObject {
    enum Phase: Equatable { case playing, roundEnd, gameOver }

    @Published private(set) var players: [KemsPlayer]
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var current = 0
    @Published private(set) var table: [Card] = []
    @Published private(set) var stock: [Card] = []
    @Published private(set) var passes = 0
    @Published private(set) var round = 0
    @Published private(set) var turnCount = 0
    @Published private(set) var lastEvent: String? = nil
    @Published private(set) var history: [KemsRoundRecord] = []

    let human = 0
    let settings: KemsSettings
    var frozen = false
    private var swept: [Card] = []
    private var botTask: Task<Void, Never>?
    private var starter: Int

    static let botNames = ["Ana", "Mihai", "Ioana", "Radu", "Elena"]

    init(settings: KemsSettings = KemsSettings()) {
        self.settings = settings
        var list = [KemsPlayer(id: 0, name: L("name.you"), isHuman: true)]
        for i in 1..<max(2, min(KemsRules.maxPlayers, settings.players)) {
            list.append(KemsPlayer(id: i, name: Self.botNames[i - 1], isHuman: false))
        }
        players = list
        starter = Int.random(in: 0..<list.count)
        startRound()
    }

    var n: Int { players.count }
    /// Ai patru la fel: poți striga „Kems!”.
    var humanHasKems: Bool { phase == .playing && KemsRules.isKems(players[human].hand) }

    // MARK: Flux

    private func startRound() {
        var d = Suit.allCases.flatMap { s in (2...14).map { Card(suit: s, rank: $0) } }.shuffled()
        for i in players.indices {
            players[i].hand = Self.sortHand(Array(d.suffix(KemsRules.handSize)))
            d.removeLast(KemsRules.handSize)
            players[i].lastTaken = nil
        }
        table = Array(d.suffix(KemsRules.tableSize))
        d.removeLast(KemsRules.tableSize)
        stock = d
        swept = []
        passes = 0
        turnCount = 0
        lastEvent = nil
        phase = .playing
        current = starter
        // cineva a primit din prima patru la fel
        if let lucky = players.first(where: { (!$0.isHuman || frozen) && KemsRules.isKems($0.hand) }) {
            endRound(winner: lucky.id)
            return
        }
        runBots()
    }

    static func sortHand(_ h: [Card]) -> [Card] {
        h.sorted { ($0.rank, $0.suit.rawValue) < ($1.rank, $1.suit.rawValue) }
    }

    func isLegal(_ m: KemsMove, for p: Int) -> Bool {
        guard phase == .playing, p == current else { return false }
        guard case .swap(let give, let take) = m else { return true }
        return !give.isEmpty && give.count == take.count
            && Set(give).count == give.count && Set(take).count == take.count
            && give.allSatisfy { players[p].hand.contains($0) } && take.allSatisfy { table.contains($0) }
    }

    func humanSwap(give: [Card], take: [Card]) {
        guard current == human, isLegal(.swap(give: give, take: take), for: human) else { return }
        Haptics.tap()
        apply(.swap(give: give, take: take), by: human)
        runBots()
    }

    func humanPass() {
        guard phase == .playing, current == human else { return }
        Haptics.tap()
        apply(.pass, by: human)
        runBots()
    }

    /// Butonul „KEMS!”.
    func shoutKems() {
        guard humanHasKems else { return }
        botTask?.cancel()
        endRound(winner: human)
    }

    func nextRound() {
        guard phase == .roundEnd else { return }
        round += 1
        starter = (starter + 1) % n
        startRound()
    }

    func stop() { botTask?.cancel() }

    private func apply(_ m: KemsMove, by p: Int) {
        guard isLegal(m, for: p) else { return }
        let name = players[p].name
        switch m {
        case .pass:
            passes += 1
            lastEvent = L("kems.event.pass", name)
        case .swap(let give, let take):
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                for (g, t) in zip(give, take) {
                    guard let hi = players[p].hand.firstIndex(of: g), let ti = table.firstIndex(of: t) else { continue }
                    players[p].hand[hi] = t
                    table[ti] = g
                }
                players[p].hand = Self.sortHand(players[p].hand)
                players[p].lastTaken = take.last?.rank
                passes = 0
                lastEvent = L("kems.event.swap", name, take.map(\.label).joined(separator: " "), give.map(\.label).joined(separator: " "))
            }
            // adversarii strigă imediat; tu apeși butonul
            if (p != human || frozen) && KemsRules.isKems(players[p].hand) {
                endRound(winner: p)
                return
            }
        }
        turnCount += 1
        if turnCount > 2000 {
            endRound(winner: nil)
            return
        }
        if passes >= n { refreshTable() }
        current = (p + 1) % n
    }

    /// Nimeni n-a mai vrut nimic: cele patru cărți pleacă și vin altele.
    private func refreshTable() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            swept += table
            if stock.count < KemsRules.tableSize {
                stock = (stock + swept).shuffled()
                swept = []
            }
            table = Array(stock.suffix(KemsRules.tableSize))
            stock.removeLast(KemsRules.tableSize)
            passes = 0
            lastEvent = L("kems.event.newCards")
        }
    }

    private func endRound(winner w: Int?) {
        if let w { players[w].roundsWon += 1 }
        history.append(KemsRoundRecord(id: round, winner: w, hands: players.map(\.hand)))
        lastEvent = w.map { L("kems.event.kems", players[$0].name) }
        if w == human && !frozen { Haptics.success() }
        let done = w.map { players[$0].roundsWon >= settings.targetWins } ?? false
        phase = done ? .gameOver : .roundEnd
    }

    // MARK: Derulare rapidă (capturi + test de anduranță)

    @discardableResult
    func fastForward(maxSteps: Int = 100_000, until stop: (KemsEngine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            switch phase {
            case .playing: apply(KemsBot.choose(for: current, engine: self, mistakes: true), by: current)
            case .roundEnd: nextRound()
            case .gameOver: return stop(self)
            }
        }
        return stop(self)
    }

    private func runBots() {
        botTask?.cancel()
        guard !frozen else { return }
        botTask = Task { [weak self] in await self?.botLoop() }
    }

    private func botLoop() async {
        while !Task.isCancelled {
            guard phase == .playing, current != human else { return }
            try? await Task.sleep(nanoseconds: UInt64(1.0 / max(settings.speed, 0.25) * 1_000_000_000))
            if Task.isCancelled { return }
            let p = current
            guard phase == .playing, p != human else { return }
            apply(KemsBot.choose(for: p, engine: self, mistakes: true), by: p)
        }
    }
}

// MARK: - Adversarii (văd masa, propria mână și ce au luat ceilalți)

@MainActor
enum KemsBot {
    static func choose(for p: Int, engine e: KemsEngine, mistakes: Bool) -> KemsMove {
        let hand = e.players[p].hand
        if mistakes, Double.random(in: 0..<1) < e.settings.difficulty.mistakeRate * 0.6 { return .pass }

        func inHand(_ r: Int) -> Int { hand.filter { $0.rank == r }.count }
        let best = hand.map { inHand($0.rank) }.max() ?? 0
        // valoarea la care aș avea cele mai multe cărți, cu ce e pe masă
        var pick: (rank: Int, total: Int, mine: Int)? = nil
        for r in Set(e.table.map(\.rank)).sorted(by: >) {
            let mine = inHand(r)
            let total = min(KemsRules.handSize, mine + e.table.filter { $0.rank == r }.count)
            if pick == nil || (total, mine) > (pick!.total, pick!.mine) { pick = (r, total, mine) }
        }
        guard let target = pick, target.total > best else {
            return .pass
        }
        let take = Array(e.table.filter { $0.rank == target.rank }.prefix(KemsRules.handSize - target.mine))
        // ce urmăresc ceilalți (se vede din ce au luat): nu le dau cărțile acelea, dacă am de ales
        let wanted = Set(e.players.filter { $0.id != p }.compactMap(\.lastTaken))
        let careful = e.settings.difficulty != .easy
        let spare = hand.filter { $0.rank != target.rank }.sorted { a, b in
            let ka = (careful && wanted.contains(a.rank) ? 1 : 0, inHand(a.rank), a.rank, a.suit.rawValue)
            let kb = (careful && wanted.contains(b.rank) ? 1 : 0, inHand(b.rank), b.rank, b.suit.rawValue)
            return ka < kb
        }
        let k = min(take.count, spare.count)
        guard k > 0 else { return .pass }
        return .swap(give: Array(spare.prefix(k)), take: Array(take.prefix(k)))
    }
}
