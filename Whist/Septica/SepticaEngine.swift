import Foundation
import SwiftUI

/// Șeptică — 32 de cărți (de la 7 la As), câte 4 în mână.
///
/// Primul pune o carte; ceilalți răspund cu câte una. „Taie” cartea de aceeași valoare cu prima și orice 7
/// (în trei, și 8). Levata e a ultimului care a tăiat. Dacă levata e la adversar, cel care a început poate
/// continua cu o tăietură și se mai joacă un rând. Punctele sunt zecii și așii: 8 în total.
enum SepticaRules {
    static let handSize = 4

    static func deck(players n: Int) -> [Card] {
        var d = Suit.allCases.flatMap { s in (7...14).map { Card(suit: s, rank: $0) } }
        // în trei se scot doi de 8, ca să se împartă egal
        if n == 3 { d.removeAll { $0.rank == 8 && ($0.suit == .spades || $0.suit == .clubs) } }
        return d
    }

    static func isCut(_ c: Card, players n: Int) -> Bool { c.rank == 7 || (n == 3 && c.rank == 8) }
    static func points(_ c: Card) -> Int { c.rank == 10 || c.rank == 14 ? 1 : 0 }
}

enum SepticaAction: Equatable {
    case play(Card)
    /// Cel care a început nu mai continuă: levata rămâne la adversar.
    case yield
}

struct SepticaSettings {
    var players = 2
    var targetWins = 3
    var difficulty: MacaoDifficulty = .medium
    var speed = 1.0
}

struct SepticaPlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    var hand: [Card] = []
}

struct SepticaPlay: Identifiable, Equatable {
    let player: Int
    let card: Card
    var id: Int { card.id }
}

struct SepticaRecord: Identifiable {
    let id: Int
    let points: [Int]
    /// `nil` la egalitate.
    let winner: Int?
}

@MainActor
final class SepticaEngine: ObservableObject {
    enum Phase: Equatable { case playing, handEnd, gameOver }
    enum Stage: Equatable { case play, decide, collect }

    @Published private(set) var players: [SepticaPlayer]
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var stage: Stage = .play
    @Published private(set) var current = 0
    @Published private(set) var leader = 0
    @Published private(set) var holder = 0
    @Published private(set) var trick: [SepticaPlay] = []
    @Published private(set) var stock: [Card] = []
    /// Punctele din runda asta, pe echipe.
    @Published private(set) var points: [Int] = []
    @Published private(set) var handsWon: [Int] = []
    @Published private(set) var round = 0
    @Published private(set) var lastEvent: String? = nil
    @Published private(set) var history: [SepticaRecord] = []

    let human = 0
    let settings: SepticaSettings
    var frozen = false
    private var botTask: Task<Void, Never>?
    private var starter: Int

    static let botNames = ["Ana", "Mihai", "Ioana"]

    init(settings: SepticaSettings = SepticaSettings()) {
        self.settings = settings
        var list = [SepticaPlayer(id: 0, name: L("name.you"), isHuman: true)]
        for i in 1..<max(2, min(4, settings.players)) {
            list.append(SepticaPlayer(id: i, name: Self.botNames[i - 1], isHuman: false))
        }
        players = list
        starter = Int.random(in: 0..<list.count)
        handsWon = Array(repeating: 0, count: list.count == 4 ? 2 : list.count)
        startHand()
    }

    var n: Int { players.count }
    var teamCount: Int { n == 4 ? 2 : n }
    func team(of p: Int) -> Int { n == 4 ? p % 2 : p }
    var leadRank: Int? { trick.first?.card.rank }
    var trickPoints: Int { trick.reduce(0) { $0 + SepticaRules.points($1.card) } }

    /// Cartea asta ar lua levata acum?
    func takes(_ c: Card) -> Bool {
        guard let lead = leadRank else { return true }
        return c.rank == lead || SepticaRules.isCut(c, players: n)
    }

    func isLegal(_ a: SepticaAction, for p: Int) -> Bool {
        guard phase == .playing, p == current else { return false }
        switch (stage, a) {
        case (.play, .play(let c)): return players[p].hand.contains(c)
        case (.decide, .play(let c)): return players[p].hand.contains(c) && takes(c)
        case (.decide, .yield): return true
        default: return false
        }
    }

    // MARK: Flux

    private func startHand() {
        var d = SepticaRules.deck(players: n).shuffled()
        for i in players.indices {
            players[i].hand = Self.sortHand(Array(d.suffix(SepticaRules.handSize)))
            d.removeLast(SepticaRules.handSize)
        }
        stock = d
        trick = []
        points = Array(repeating: 0, count: teamCount)
        leader = starter
        holder = starter
        current = starter
        stage = .play
        lastEvent = nil
        phase = .playing
        runBots()
    }

    static func sortHand(_ h: [Card]) -> [Card] {
        h.sorted { ($0.rank, $0.suit.rawValue) < ($1.rank, $1.suit.rawValue) }
    }

    func humanPlay(_ c: Card) {
        guard current == human, isLegal(.play(c), for: human) else { return }
        Haptics.tap()
        apply(.play(c), by: human)
        runBots()
    }

    func humanYield() {
        guard current == human, isLegal(.yield, for: human) else { return }
        Haptics.tap()
        apply(.yield, by: human)
        runBots()
    }

    func nextHand() {
        guard phase == .handEnd else { return }
        round += 1
        starter = (starter + 1) % n
        startHand()
    }

    func stop() { botTask?.cancel() }

    private func apply(_ a: SepticaAction, by p: Int) {
        guard isLegal(a, for: p) else { return }
        switch a {
        case .yield:
            finishTrick()
        case .play(let c):
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                players[p].hand.removeAll { $0 == c }
                if trick.isEmpty || takes(c) { holder = p }
                trick.append(SepticaPlay(player: p, card: c))
                stage = .play
            }
            if trick.count % n != 0 {
                current = (p + 1) % n
                return
            }
            // s-a încheiat un rând: cel care a început mai poate continua doar dacă levata e la adversar
            let canGoOn = team(of: holder) != team(of: leader) && players[leader].hand.contains { takes($0) }
            if canGoOn {
                stage = .decide
                current = leader
            } else {
                finishTrick()
            }
        }
    }

    private func finishTrick() {
        stage = .collect
        current = holder
        lastEvent = L("s.event.trick", players[holder].name, trickPoints)
        if frozen { collect() }
    }

    /// Levata se strânge, se trag cărți și cel care a luat-o începe.
    private func collect() {
        guard phase == .playing, stage == .collect else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            points[team(of: holder)] += trickPoints
            trick = []
            var p = holder
            var idle = 0
            while !stock.isEmpty && idle < n {
                if players[p].hand.count < SepticaRules.handSize, let c = stock.popLast() {
                    players[p].hand.append(c)
                    idle = 0
                } else {
                    idle += 1
                }
                p = (p + 1) % n
            }
            for i in players.indices { players[i].hand = Self.sortHand(players[i].hand) }
            leader = holder
            current = holder
            stage = .play
        }
        if players.allSatisfy(\.hand.isEmpty) { endHand() }
    }

    private func endHand() {
        let top = points.max() ?? 0
        let leaders = points.indices.filter { points[$0] == top }
        let w: Int? = leaders.count == 1 ? leaders[0] : nil
        if let w { handsWon[w] += 1 }
        history.append(SepticaRecord(id: round, points: points, winner: w))
        if w == team(of: human) && !frozen { Haptics.success() }
        let done = handsWon.contains { $0 >= settings.targetWins } || round >= 40
        phase = done ? .gameOver : .handEnd
    }

    var winnerTeam: Int { handsWon.indices.max { handsWon[$0] < handsWon[$1] } ?? 0 }

    // MARK: Derulare rapidă + adversari

    @discardableResult
    func fastForward(maxSteps: Int = 100_000, until stop: (SepticaEngine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            switch phase {
            case .playing:
                if stage == .collect { collect() } else { apply(SepticaBot.choose(for: current, engine: self, mistakes: true), by: current) }
            case .handEnd: nextHand()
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
            guard phase == .playing else { return }
            let pace = 1.0 / max(settings.speed, 0.25)
            if stage == .collect {
                try? await Task.sleep(nanoseconds: UInt64(1.5 * pace * 1_000_000_000))
                if Task.isCancelled { return }
                collect()
                continue
            }
            guard current != human else { return }
            try? await Task.sleep(nanoseconds: UInt64(0.9 * pace * 1_000_000_000))
            if Task.isCancelled { return }
            let p = current
            guard phase == .playing, stage != .collect, p != human else { continue }
            apply(SepticaBot.choose(for: p, engine: self, mistakes: true), by: p)
        }
    }
}

// MARK: - Adversarii (văd masa și propria mână)

@MainActor
enum SepticaBot {
    static func choose(for p: Int, engine e: SepticaEngine, mistakes: Bool) -> SepticaAction {
        let hand = e.players[p].hand
        let n = e.n
        func cut(_ c: Card) -> Bool { SepticaRules.isCut(c, players: n) }
        func pts(_ c: Card) -> Bool { SepticaRules.points(c) > 0 }
        // cartea de care mă lipsesc cel mai ușor: nici punct, nici tăietură
        func junk(_ cards: [Card]) -> Card? {
            cards.min { a, b in
                let ka = (cut(a) ? 2 : (pts(a) ? 1 : 0), -hand.filter { $0.rank == a.rank }.count, a.rank, a.suit.rawValue)
                let kb = (cut(b) ? 2 : (pts(b) ? 1 : 0), -hand.filter { $0.rank == b.rank }.count, b.rank, b.suit.rawValue)
                return ka < kb
            }
        }
        let slip = mistakes && Double.random(in: 0..<1) < e.settings.difficulty.mistakeRate * 0.6

        if e.stage == .decide {
            let takers = hand.filter { e.takes($0) }
            // continui doar dacă merită: sunt puncte pe masă
            guard e.trickPoints > 0 || slip, let c = takers.first(where: { !cut($0) }) ?? takers.first else { return .yield }
            return .play(c)
        }
        guard let fallback = junk(hand) else { return .yield }
        if slip, let c = hand.randomElement() { return .play(c) }

        guard let lead = e.leadRank else {
            // încep: o carte fără valoare, de preferat una din care am pereche (pot continua cu ea)
            let plain = hand.filter { !cut($0) && !pts($0) }
            if let c = plain.max(by: { a, b in
                (hand.filter { $0.rank == a.rank }.count, -a.rank) < (hand.filter { $0.rank == b.rank }.count, -b.rank)
            }) { return .play(c) }
            return .play(fallback)
        }
        let mine = e.team(of: e.holder) == e.team(of: p)
        let lastInRound = e.trick.count % n == n - 1
        if mine {
            // levata e la noi: la ultima carte din rând „ung” cu un punct
            if lastInRound, let c = hand.first(where: { pts($0) && $0.rank != lead }) { return .play(c) }
            return .play(junk(hand.filter { !e.takes($0) }) ?? fallback)
        }
        // levata e la adversar: o iau cu aceeași carte, iar cu 7 doar când sunt puncte
        if let same = hand.first(where: { $0.rank == lead && !cut($0) }), e.trickPoints > 0 || lastInRound || pts(same) {
            return .play(same)
        }
        if e.trickPoints > 0, let seven = hand.first(where: cut) { return .play(seven) }
        return .play(junk(hand.filter { !pts($0) }) ?? fallback)
    }
}
