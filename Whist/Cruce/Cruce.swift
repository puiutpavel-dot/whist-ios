import Foundation
import SwiftUI

/// Cruce — în patru, două echipe, 24 de cărți. Fiecare licitează câte puncte de joc crede că face echipa
/// (un punct de joc = 33 de puncte din cărți și anunțuri). Cine licitează cel mai mult începe, iar culoarea
/// primei lui cărți e atuul. Popa și dama de aceeași culoare, anunțate când pui una dintre ele prima: 20 (40 la atu).
struct CruceSettings {
    var target = 11
    var difficulty: MacaoDifficulty = .medium
    var speed = 1.0
}

struct CrucePlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    var hand: [Card] = []
    /// `nil` = încă n-a licitat; 0 = pas.
    var bid: Int? = nil
}

struct CruceRecord: Identifiable {
    let id: Int
    let bidder: Int
    let bid: Int
    let points: [Int]
    /// Punctele de joc trecute pe tabelă (negative dacă licitația a căzut).
    let game: [Int]
}

@MainActor
final class CruceEngine: ObservableObject {
    enum Phase: Equatable { case bidding, playing, handEnd, gameOver }
    enum Stage: Equatable { case play, collect }

    @Published private(set) var players: [CrucePlayer]
    @Published private(set) var phase: Phase = .bidding
    @Published private(set) var stage: Stage = .play
    @Published private(set) var current = 0
    @Published private(set) var holder = 0
    @Published private(set) var trick: [TrickPlay] = []
    @Published private(set) var trump: Suit? = nil
    @Published private(set) var highBid = 0
    @Published private(set) var bidder = 0
    @Published private(set) var points = [0, 0]
    @Published private(set) var scores = [0, 0]
    @Published private(set) var round = 0
    @Published private(set) var lastEvent: String? = nil
    @Published private(set) var history: [CruceRecord] = []

    let human = 0
    let settings: CruceSettings
    var frozen = false
    private var botTask: Task<Void, Never>?
    private var dealer = Int.random(in: 0..<4)

    static let botNames = ["Ana", "Mihai", "Ioana"]

    init(settings: CruceSettings = CruceSettings()) {
        self.settings = settings
        players = [CrucePlayer(id: 0, name: L("name.you"), isHuman: true)]
            + (1..<4).map { CrucePlayer(id: $0, name: Self.botNames[$0 - 1], isHuman: false) }
        startHand()
    }

    func team(of p: Int) -> Int { p % 2 }
    var names: [String] { players.map(\.name) }
    var winnerTeam: Int { scores[0] >= scores[1] ? 0 : 1 }
    static func gamePoints(_ p: Int) -> Int { p / 33 }

    private func startHand() {
        var d = TrickKit.deck().shuffled()
        for i in players.indices {
            players[i].hand = TrickKit.sortHand(Array(d.suffix(6)), trump: nil)
            d.removeLast(6)
            players[i].bid = nil
        }
        trick = []
        trump = nil
        highBid = 0
        points = [0, 0]
        stage = .play
        bidder = (dealer + 1) % 4
        current = (dealer + 1) % 4
        lastEvent = nil
        phase = .bidding
        runBots()
    }

    // MARK: Licitația: fiecare vorbește o dată

    func canBid(_ v: Int, for p: Int) -> Bool {
        phase == .bidding && p == current && (v == 0 || (v > highBid && v <= 6))
    }

    func humanBid(_ v: Int) {
        guard current == human, canBid(v, for: human) else { return }
        Haptics.tap()
        bid(v, by: human)
        runBots()
    }

    private func bid(_ v: Int, by p: Int) {
        guard canBid(v, for: p) else { return }
        players[p].bid = v
        if v > highBid {
            highBid = v
            bidder = p
        }
        lastEvent = v == 0 ? L("u.event.pass", players[p].name) : L("u.event.bid", players[p].name, v)
        if players.allSatisfy({ $0.bid != nil }) {
            // dacă toți au spus pas, cel care a împărțit joacă de 1
            if highBid == 0 {
                highBid = 1
                bidder = dealer
                players[dealer].bid = 1
            }
            current = bidder
            holder = bidder
            phase = .playing
        } else {
            current = (p + 1) % 4
        }
    }

    // MARK: Jocul

    func legal(for p: Int) -> [Card] {
        guard phase == .playing, stage == .play, p == current else { return [] }
        let hand = players[p].hand
        guard let lead = trick.first?.card else { return hand }
        let same = hand.filter { $0.suit == lead.suit }
        if !same.isEmpty { return same }
        let trumps = hand.filter { $0.suit == trump }
        return trumps.isEmpty ? hand : trumps
    }

    func humanPlay(_ c: Card) {
        guard current == human, legal(for: human).contains(c) else { return }
        Haptics.tap()
        play(c, by: human)
        runBots()
    }

    func nextHand() {
        guard phase == .handEnd else { return }
        round += 1
        dealer = (dealer + 1) % 4
        startHand()
    }

    func stop() { botTask?.cancel() }

    private func play(_ c: Card, by p: Int) {
        guard legal(for: p).contains(c) else { return }
        var note: String? = nil
        if trick.isEmpty {
            if trump == nil { trump = c.suit }
            if TrickKit.hasMarriage(c, in: players[p].hand) {
                let bonus = c.suit == trump ? 40 : 20
                points[team(of: p)] += bonus
                note = L("x.event.marriage", players[p].name, bonus)
            }
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            players[p].hand.removeAll { $0 == c }
            if let best = trick.first(where: { $0.player == holder })?.card, !trick.isEmpty {
                if TrickKit.beats(c, best, trump: trump) { holder = p }
            } else {
                holder = p
            }
            trick.append(TrickPlay(player: p, card: c))
            for i in players.indices { players[i].hand = TrickKit.sortHand(players[i].hand, trump: trump) }
            lastEvent = note ?? lastEvent
        }
        if trick.count < 4 {
            current = (p + 1) % 4
        } else {
            stage = .collect
            current = holder
            if frozen { collect() }
        }
    }

    private func collect() {
        guard phase == .playing, stage == .collect else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            points[team(of: holder)] += trick.reduce(0) { $0 + TrickKit.value($1.card) }
            trick = []
            stage = .play
            current = holder
            lastEvent = L("x.event.trick", players[holder].name)
        }
        if players.allSatisfy(\.hand.isEmpty) { endHand() }
    }

    private func endHand() {
        let bt = team(of: bidder)
        var game = [Self.gamePoints(points[0]), Self.gamePoints(points[1])]
        if game[bt] < highBid { game[bt] = -highBid }
        for t in 0..<2 { scores[t] += game[t] }
        history.append(CruceRecord(id: round, bidder: bidder, bid: highBid, points: points, game: game))
        let done = (scores.max() ?? 0) >= settings.target && scores[0] != scores[1] || round >= 80
        if done && winnerTeam == team(of: human) && !frozen { Haptics.success() }
        phase = done ? .gameOver : .handEnd
    }

    @discardableResult
    func fastForward(maxSteps: Int = 200_000, until stop: (CruceEngine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            switch phase {
            case .bidding: bid(CruceBot.bid(for: current, engine: self), by: current)
            case .playing:
                if stage == .collect { collect() } else { play(CruceBot.choose(for: current, engine: self, mistakes: true), by: current) }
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
            guard phase == .bidding || phase == .playing else { return }
            let pace = 1.0 / max(settings.speed, 0.25)
            if phase == .playing && stage == .collect {
                try? await Task.sleep(nanoseconds: UInt64(1.5 * pace * 1_000_000_000))
                if Task.isCancelled { return }
                collect()
                continue
            }
            guard current != human else { return }
            try? await Task.sleep(nanoseconds: UInt64(0.9 * pace * 1_000_000_000))
            if Task.isCancelled { return }
            guard current != human else { continue }
            if phase == .bidding {
                bid(CruceBot.bid(for: current, engine: self), by: current)
            } else if phase == .playing && stage == .play {
                play(CruceBot.choose(for: current, engine: self, mistakes: true), by: current)
            }
        }
    }
}

@MainActor
enum CruceBot {
    /// Câte puncte de joc ar face mâna, cu cea mai bună culoare ca atu.
    static func estimate(_ hand: [Card]) -> (bid: Int, suit: Suit) {
        var best = (score: -1, suit: Suit.spades)
        for s in Suit.allCases {
            let mine = hand.filter { $0.suit == s }
            var score = mine.count * 9 + mine.reduce(0) { $0 + TrickKit.value($1) }
            score += hand.filter { $0.suit != s && $0.rank == 14 }.count * 11
            for other in Suit.allCases where hand.contains(Card(suit: other, rank: 12)) && hand.contains(Card(suit: other, rank: 13)) {
                score += other == s ? 40 : 20
            }
            if score > best.score { best = (score, s) }
        }
        return (min(4, best.score / 36), best.suit)
    }

    static func bid(for p: Int, engine e: CruceEngine) -> Int {
        let want = estimate(e.players[p].hand).bid
        return want > e.highBid ? want : 0
    }

    static func choose(for p: Int, engine e: CruceEngine, mistakes: Bool) -> Card {
        let options = e.legal(for: p)
        let hand = e.players[p].hand
        func cost(_ c: Card) -> Int { TrickKit.value(c) + (c.suit == e.trump ? 12 : 0) }
        guard let low = options.min(by: { (cost($0), $0.id) < (cost($1), $1.id) }) else { return hand.first ?? Card(suit: .spades, rank: 9) }
        if mistakes, Double.random(in: 0..<1) < e.settings.difficulty.mistakeRate * 0.6, let c = options.randomElement() { return c }

        guard let lead = e.trick.first?.card else {
            // prima carte a rundei alege atuul: culoarea cea mai bună, cu anunțul dacă îl am
            let suit = e.trump ?? estimate(hand).suit
            if e.trump == nil {
                let mine = options.filter { $0.suit == suit }
                if let m = mine.first(where: { TrickKit.hasMarriage($0, in: hand) }) { return m }
                if let top = mine.max(by: { TrickKit.strength($0) < TrickKit.strength($1) }) { return top }
            }
            if let m = options.first(where: { TrickKit.hasMarriage($0, in: hand) }) { return m }
            // așii merg singuri; altfel o carte mică
            if let ace = options.first(where: { $0.rank == 14 }) { return ace }
            return options.filter { $0.suit != suit }.min(by: { (cost($0), $0.id) < (cost($1), $1.id) }) ?? low
        }
        _ = lead
        guard let best = e.trick.first(where: { $0.player == e.holder })?.card else { return low }
        let partnerHolds = e.team(of: e.holder) == e.team(of: p)
        let last = e.trick.count == 3
        if partnerHolds && (last || best.rank == 14 || best.suit == e.trump) {
            // levata e a noastră: „ung” cu cea mai valoroasă carte care nu e atu
            let fat = options.filter { $0.suit != e.trump }.max { (TrickKit.value($0), $0.id) < (TrickKit.value($1), $1.id) }
            return fat ?? low
        }
        let winners = options.filter { TrickKit.beats($0, best, trump: e.trump) }
        if !partnerHolds, let w = winners.min(by: { (cost($0), $0.id) < (cost($1), $1.id) }) {
            // la aceeași culoare iau cu cea mai mare, ca să strâng puncte
            let same = winners.filter { $0.suit == best.suit }
            return same.max { TrickKit.strength($0) < TrickKit.strength($1) } ?? w
        }
        return low
    }
}

// MARK: - Ecrane

extension Theme {
    static let cruce = Color(hex: 0xDC2626)
    static let cruceGradient = [Color(hex: 0xB91C1C), Color(hex: 0x5F1010), Color(hex: 0x1F0606)]
}

struct CruceArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        ZStack {
            CardView(card: Card(suit: .hearts, rank: 14), width: cardWidth).rotationEffect(.degrees(90))
            CardView(card: Card(suit: .spades, rank: 10), width: cardWidth)
        }
    }
}

struct CruceMenuView: View {
    @AppStorage("cruce.target") private var target = 11
    @AppStorage("cruce.difficulty") private var difficulty = 1
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("cruce.games") private var gamesPlayed = 0
    @AppStorage("cruce.wins") private var gamesWon = 0
    @AppStorage("cruce.best") private var bestScore = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("u.title"), tagline: L("u.menu.tagline"), gradient: Theme.cruceGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(bestScore)", L("k.stat.best"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { CruceArt(cardWidth: 62) }) {
            Text(L("u.menu.team")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
            Divider().overlay(Theme.line)
            MenuLabel(L("k.menu.target"))
            Pills(options: [11, 15, 21], selection: $target) { "\($0)" }
            Divider().overlay(Theme.line)
            MenuLabel(L("c.menu.difficulty"))
            Pills(options: [0, 1, 2], selection: $difficulty) { MacaoDifficulty(rawValue: $0)?.title ?? "" }
            Divider().overlay(Theme.line)
            MenuLabel(L("w.menu.speed"))
            Pills(options: [0.6, 1.0, 1.8], selection: $speed) {
                $0 < 0.9 ? L("w.speed.slow") : ($0 < 1.5 ? L("w.speed.normal") : L("w.speed.fast"))
            }
        }
        .fullScreenCover(isPresented: $playing) {
            CruceGameView(settings: CruceSettings(target: target, difficulty: MacaoDifficulty(rawValue: difficulty) ?? .medium, speed: speed)) { won, score in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                bestScore = max(bestScore, score)
            }
        }
        .sheet(isPresented: $showRules) { CruceRulesView() }
    }
}

struct CruceRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("u.r.title"), color: Theme.cruce, rules: [
            ("flag.checkered", L("u.r.goal.t"), L("u.r.goal.x")),
            ("rectangle.on.rectangle", L("u.r.cards.t"), L("u.r.cards.x")),
            ("hand.raised.fill", L("u.r.bid.t"), L("u.r.bid.x")),
            ("arrow.triangle.2.circlepath", L("u.r.play.t"), L("u.r.play.x")),
            ("heart.fill", L("u.r.marriage.t"), L("u.r.marriage.x")),
            ("sum", L("u.r.score.t"), L("u.r.score.x")),
        ])
    }
}

struct CruceGameView: View {
    @StateObject private var engine: CruceEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: CruceSettings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: CruceEngine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: CruceEngine) {
        _engine = StateObject(wrappedValue: engine)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    private var myTurn: Bool { engine.current == engine.human && (engine.phase == .bidding || (engine.phase == .playing && engine.stage == .play)) }
    private func teamName(_ t: Int) -> String { L(t == 0 ? "k.team.us" : "k.team.them") }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 10) {
                SimpleTopBar(title: L("c.round", engine.round + 1), subtitle: L("k.target", engine.settings.target),
                             onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                             onRules: { showRules = true })
                HStack(spacing: 6) {
                    ForEach(engine.players.dropFirst()) { p in
                        SimpleOpponentTile(name: p.name, index: p.id,
                                           line1: p.hand.count == 1 ? L("w.cards.one") : L("w.cards.n", p.hand.count),
                                           line2: p.bid.map { $0 == 0 ? L("u.pass") : L("u.bid", $0) } ?? "",
                                           active: engine.current == p.id && (engine.phase == .bidding || (engine.phase == .playing && engine.stage == .play)),
                                           tag: p.id == 2 ? L("k.partner") : nil)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 10) {
                    HStack(spacing: 14) {
                        VStack(spacing: 2) {
                            Text(L("x.trump").uppercased()).font(.system(size: 9, weight: .heavy)).foregroundStyle(Theme.muted)
                            TrumpChip(suit: engine.trump, size: 38)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            if engine.highBid > 0 {
                                Text(L("u.contract", engine.players[engine.bidder].name, engine.highBid))
                                    .font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                            }
                            Text(verbatim: "\(teamName(0)) \(engine.points[0]) · \(teamName(1)) \(engine.points[1])")
                                .font(Theme.font(13, .semibold)).foregroundStyle(Theme.ink)
                            Text(L("u.score", engine.scores[0], engine.scores[1])).font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.top, 10)
                    Spacer(minLength: 0)
                    if engine.phase == .bidding {
                        Text(L("u.bidding")).font(Theme.display(26)).foregroundStyle(Theme.ink)
                    } else {
                        TrickRow(plays: engine.trick, names: engine.names, winner: engine.stage == .collect ? engine.holder : nil, width: 62)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TableFelt())
                VStack(spacing: 2) {
                    let p = engine.players[engine.current]
                    Text(p.isHuman ? L("w.turn.you") : L("w.turn.playing", p.name))
                        .font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                    Text(detailLine).font(Theme.font(13, .semibold)).foregroundStyle(myTurn ? Theme.gold : Theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Group {
                    if engine.phase == .bidding && myTurn {
                        HStack(spacing: 6) {
                            bidButton(0)
                            ForEach(1...6, id: \.self) { v in bidButton(v) }
                        }
                    } else {
                        Color.clear
                    }
                }
                .frame(height: 44)
                PlayableHand(cards: engine.players[0].hand, playable: Set(engine.legal(for: 0)),
                             active: engine.phase == .playing && myTurn) { engine.humanPlay($0) }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            if engine.phase == .handEnd || engine.phase == .gameOver {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { CruceRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.phase) { _, p in
            guard p == .gameOver, !reported else { return }
            reported = true
            onFinish(engine.winnerTeam == 0, engine.scores[0])
        }
        .onDisappear { engine.stop() }
    }

    private func bidButton(_ v: Int) -> some View {
        let ok = engine.canBid(v, for: engine.human)
        return Button { engine.humanBid(v) } label: {
            Text(v == 0 ? L("u.pass") : "\(v)").font(Theme.font(15, .bold))
                .foregroundStyle(v == 0 ? Theme.ink : Theme.onPrimary)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: v == 0 ? 70 : .infinity).padding(.vertical, 11)
                .background(Capsule().fill(v == 0 ? Theme.raised : Theme.primary))
        }
        .buttonStyle(.plain)
        .disabled(!ok)
        .opacity(ok ? 1 : 0.35)
    }

    private var detailLine: String {
        guard myTurn else { return engine.lastEvent ?? "" }
        if engine.phase == .bidding {
            let b = CruceBot.bid(for: engine.human, engine: engine)
            return L("c.tip", b == 0 ? L("u.tip.pass") : L("u.tip.bid", b))
        }
        let c = CruceBot.choose(for: engine.human, engine: engine, mistakes: false)
        if engine.trump == nil { return L("c.tip", L("u.tip.trump", c.label)) }
        if engine.trick.isEmpty && TrickKit.hasMarriage(c, in: engine.players[0].hand) { return L("c.tip", L("x.tip.marriage", c.label)) }
        return L("c.tip", L("s.tip.play", c.label))
    }

    private var summary: some View {
        let over = engine.phase == .gameOver
        let rec = engine.history.last
        return VStack(spacing: 14) {
            if over {
                let won = engine.winnerTeam == 0
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
                Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else if let rec {
                let made = rec.game[engine.team(of: rec.bidder)] >= 0
                Text(made ? L("u.summary.made") : L("u.summary.failed")).font(Theme.display(30)).foregroundStyle(Theme.ink)
                Text(L("u.contract", engine.players[rec.bidder].name, rec.bid)).font(Theme.font(14, .bold)).foregroundStyle(Theme.gold)
            }
            VStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { t in
                    HStack {
                        Text(teamName(t)).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(L("s.points", rec?.points[t] ?? 0)).font(Theme.font(13, .bold)).foregroundStyle(Theme.muted)
                        Text(verbatim: (rec?.game[t] ?? 0) >= 0 ? "+\(rec?.game[t] ?? 0)" : "\(rec?.game[t] ?? 0)")
                            .font(Theme.font(14, .heavy)).foregroundStyle((rec?.game[t] ?? 0) >= 0 ? Theme.green : Theme.accent)
                            .frame(width: 34, alignment: .trailing)
                        Text(verbatim: "\(engine.scores[t])").font(Theme.font(17, .heavy)).foregroundStyle(Theme.primary)
                            .frame(width: 40, alignment: .trailing)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(t == 0 ? Theme.soft : Theme.bg))
                }
            }
            if over { Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle()) }
            else { Button(L("c.nextRound")) { withAnimation(.spring) { engine.nextHand() } }.buttonStyle(PrimaryButtonStyle()) }
        }
        .panel(padding: 20)
        .frame(maxWidth: 440)
    }
}
