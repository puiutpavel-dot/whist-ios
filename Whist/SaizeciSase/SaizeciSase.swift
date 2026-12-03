import Foundation
import SwiftUI

/// 66 (Șaizeci și șase) — în doi, cu 24 de cărți. Câștigă runda cine strânge primul 66 de puncte.
///
/// Cât mai sunt cărți în pachet pui orice carte; după aceea trebuie să răspunzi la culoare.
/// Popa și dama de aceeași culoare, anunțate când pui una dintre ele prima: 20 de puncte (40 la atu).
struct S66Settings {
    var target = 5
    var difficulty: MacaoDifficulty = .medium
    var speed = 1.0
}

struct S66Record: Identifiable {
    let id: Int
    let winner: Int
    let points: [Int]
    let gamePoints: Int
}

@MainActor
final class S66Engine: ObservableObject {
    enum Phase: Equatable { case playing, handEnd, gameOver }
    enum Stage: Equatable { case play, collect }

    @Published private(set) var hands: [[Card]] = [[], []]
    @Published private(set) var stock: [Card] = []
    @Published private(set) var trump: Suit = .spades
    @Published private(set) var trick: [TrickPlay] = []
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var stage: Stage = .play
    @Published private(set) var current = 0
    @Published private(set) var holder = 0
    @Published private(set) var points = [0, 0]
    @Published private(set) var tricks = [0, 0]
    @Published private(set) var score = [0, 0]
    @Published private(set) var round = 0
    @Published private(set) var lastEvent: String? = nil
    @Published private(set) var history: [S66Record] = []

    let human = 0
    let settings: S66Settings
    let names: [String]
    var frozen = false
    private var botTask: Task<Void, Never>?
    private var starter = Int.random(in: 0..<2)

    init(settings: S66Settings = S66Settings()) {
        self.settings = settings
        names = [L("name.you"), "Ana"]
        startHand()
    }

    /// Cartea de atu de sub pachet.
    var upcard: Card? { stock.first }
    /// Cât mai sunt cărți în pachet nu ești obligat să răspunzi la culoare.
    var open: Bool { !stock.isEmpty }

    func legal(for p: Int) -> [Card] {
        guard phase == .playing, stage == .play, p == current else { return [] }
        let hand = hands[p]
        guard let lead = trick.first?.card, !open else { return hand }
        let same = hand.filter { $0.suit == lead.suit }
        if !same.isEmpty {
            let higher = same.filter { TrickKit.strength($0) > TrickKit.strength(lead) }
            return higher.isEmpty ? same : higher
        }
        let trumps = hand.filter { $0.suit == trump }
        return trumps.isEmpty ? hand : trumps
    }

    private func startHand() {
        var d = TrickKit.deck().shuffled()
        for p in 0..<2 {
            hands[p] = Array(d.suffix(6))
            d.removeLast(6)
        }
        stock = d
        trump = d[0].suit
        for p in 0..<2 { hands[p] = TrickKit.sortHand(hands[p], trump: trump) }
        trick = []
        points = [0, 0]
        tricks = [0, 0]
        stage = .play
        current = starter
        holder = starter
        lastEvent = nil
        phase = .playing
        runBots()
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
        starter = 1 - starter
        startHand()
    }

    func stop() { botTask?.cancel() }

    private func play(_ c: Card, by p: Int) {
        guard legal(for: p).contains(c) else { return }
        var note: String? = nil
        if trick.isEmpty {
            // cine are 9 de atu îl schimbă singur cu atuul de sub pachet
            if let up = upcard, stock.count >= 2, up.rank != 9,
               let i = hands[p].firstIndex(where: { $0.suit == trump && $0.rank == 9 }), hands[p][i] != c {
                stock[0] = hands[p][i]
                hands[p][i] = up
                note = L("x.event.swap", names[p])
            }
            if TrickKit.hasMarriage(c, in: hands[p]) {
                let bonus = c.suit == trump ? 40 : 20
                points[p] += bonus
                note = L("x.event.marriage", names[p], bonus)
            }
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            hands[p].removeAll { $0 == c }
            hands[p] = TrickKit.sortHand(hands[p], trump: trump)
            if let lead = trick.first?.card {
                holder = TrickKit.beats(c, lead, trump: trump) ? p : trick[0].player
            } else {
                holder = p
            }
            trick.append(TrickPlay(player: p, card: c))
            lastEvent = note ?? lastEvent
        }
        if trick.count == 1 {
            // anunțul poate încheia runda pe loc, dacă ai luat deja o levată
            if points[p] >= 66 && tricks[p] > 0 {
                endHand(winner: p)
                return
            }
            current = 1 - p
        } else {
            stage = .collect
            current = holder
            if frozen { collect() }
        }
    }

    private func collect() {
        guard phase == .playing, stage == .collect else { return }
        let w = holder
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            points[w] += trick.reduce(0) { $0 + TrickKit.value($1.card) }
            tricks[w] += 1
            trick = []
            for p in [w, 1 - w] {
                if let c = stock.popLast() { hands[p].append(c) }
                hands[p] = TrickKit.sortHand(hands[p], trump: trump)
            }
            stage = .play
            current = w
            lastEvent = L("x.event.trick", names[w])
        }
        if hands[0].isEmpty && hands[1].isEmpty {
            points[w] += 10
            // fără 66 la nimeni, câștigă cine a luat ultima levată
            let winner = points[0] >= 66 || points[1] >= 66 ? (points[0] >= points[1] ? 0 : 1) : w
            endHand(winner: winner)
        } else if points[w] >= 66 {
            endHand(winner: w)
        }
    }

    private func endHand(winner w: Int) {
        let l = 1 - w
        let gp = tricks[l] == 0 ? 3 : (points[l] < 33 ? 2 : 1)
        score[w] += gp
        history.append(S66Record(id: round, winner: w, points: points, gamePoints: gp))
        if w == human && !frozen { Haptics.success() }
        phase = score[w] >= settings.target ? .gameOver : .handEnd
    }

    var winner: Int { score[0] >= score[1] ? 0 : 1 }

    @discardableResult
    func fastForward(maxSteps: Int = 50_000, until stop: (S66Engine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            switch phase {
            case .playing:
                if stage == .collect { collect() } else { play(S66Bot.choose(for: current, engine: self, mistakes: true), by: current) }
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
                try? await Task.sleep(nanoseconds: UInt64(1.4 * pace * 1_000_000_000))
                if Task.isCancelled { return }
                collect()
                continue
            }
            guard current != human else { return }
            try? await Task.sleep(nanoseconds: UInt64(0.9 * pace * 1_000_000_000))
            if Task.isCancelled { return }
            guard phase == .playing, stage == .play, current != human else { continue }
            play(S66Bot.choose(for: current, engine: self, mistakes: true), by: current)
        }
    }
}

@MainActor
enum S66Bot {
    static func choose(for p: Int, engine e: S66Engine, mistakes: Bool) -> Card {
        let options = e.legal(for: p)
        let hand = e.hands[p]
        func low(_ cards: [Card]) -> Card? {
            cards.min { (TrickKit.value($0) + ($0.suit == e.trump ? 6 : 0), $0.id) < (TrickKit.value($1) + ($1.suit == e.trump ? 6 : 0), $1.id) }
        }
        guard let fallback = low(options) else { return hand.first ?? Card(suit: .spades, rank: 9) }
        if mistakes, Double.random(in: 0..<1) < e.settings.difficulty.mistakeRate * 0.6, let c = options.randomElement() { return c }

        guard let lead = e.trick.first?.card else {
            // încep: întâi un anunț, apoi, cu pachetul închis, cărțile mari
            if let m = options.filter({ TrickKit.hasMarriage($0, in: hand) }).max(by: { ($0.suit == e.trump ? 1 : 0, $0.id) < ($1.suit == e.trump ? 1 : 0, $1.id) }) {
                return m
            }
            if !e.open, let top = options.max(by: { (TrickKit.strength($0), $0.id) < (TrickKit.strength($1), $1.id) }) { return top }
            // nu stric o pereche popă–damă și nu dau atuuri
            let free = options.filter { $0.suit != e.trump && !($0.rank == 12 || $0.rank == 13) }
            return low(free) ?? fallback
        }
        let winners = options.filter { TrickKit.beats($0, lead, trump: e.trump) }
        let worth = TrickKit.value(lead)
        if let cheap = winners.min(by: { (TrickKit.value($0) + ($0.suit == e.trump ? 20 : 0), $0.id) < (TrickKit.value($1) + ($1.suit == e.trump ? 20 : 0), $1.id) }) {
            // iau levata dacă merită: are puncte, o iau fără atu sau îmi ajunge pentru 66
            let gain = worth + TrickKit.value(cheap)
            if !e.open || worth >= 10 || cheap.suit != e.trump || e.points[p] + gain >= 66 { return cheap }
        }
        return low(options.filter { !winners.contains($0) }) ?? fallback
    }
}

// MARK: - Ecrane

extension Theme {
    static let s66 = Color(hex: 0xD97706)
    static let s66Gradient = [Color(hex: 0xB45309), Color(hex: 0x6B2F0A), Color(hex: 0x241003)]
}

struct S66Art: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        HStack(spacing: -cardWidth * 0.35) {
            CardView(card: Card(suit: .hearts, rank: 13), width: cardWidth).rotationEffect(.degrees(-10))
            CardView(card: Card(suit: .hearts, rank: 12), width: cardWidth).rotationEffect(.degrees(8))
        }
    }
}

struct S66MenuView: View {
    @AppStorage("s66.target") private var target = 5
    @AppStorage("s66.difficulty") private var difficulty = 1
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("s66.games") private var gamesPlayed = 0
    @AppStorage("s66.wins") private var gamesWon = 0
    @AppStorage("s66.rounds") private var roundsWon = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: "66", tagline: L("x.menu.tagline"), gradient: Theme.s66Gradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(roundsWon)", L("m.stat.rounds"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { S66Art(cardWidth: 66) }) {
            MenuLabel(L("x.menu.target"))
            Pills(options: [3, 5, 7], selection: $target) { "\($0)" }
            Text(L("x.menu.targetText")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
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
            S66GameView(settings: S66Settings(target: target, difficulty: MacaoDifficulty(rawValue: difficulty) ?? .medium, speed: speed)) { won, rounds in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                roundsWon += rounds
            }
        }
        .sheet(isPresented: $showRules) { S66RulesView() }
    }
}

struct S66RulesView: View {
    var body: some View {
        SimpleRulesView(title: L("x.r.title"), color: Theme.s66, rules: [
            ("flag.checkered", L("x.r.goal.t"), L("x.r.goal.x")),
            ("rectangle.on.rectangle", L("x.r.cards.t"), L("x.r.cards.x")),
            ("arrow.triangle.2.circlepath", L("x.r.play.t"), L("x.r.play.x")),
            ("heart.fill", L("x.r.marriage.t"), L("x.r.marriage.x")),
            ("trophy.fill", L("x.r.score.t"), L("x.r.score.x")),
        ])
    }
}

struct S66GameView: View {
    @StateObject private var engine: S66Engine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: S66Settings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: S66Engine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: S66Engine) {
        _engine = StateObject(wrappedValue: engine)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    private var myTurn: Bool { engine.phase == .playing && engine.stage == .play && engine.current == engine.human }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 10) {
                SimpleTopBar(title: L("c.round", engine.round + 1), subtitle: L("x.target", engine.settings.target),
                             onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                             onRules: { showRules = true })
                HStack(spacing: 8) {
                    SimpleOpponentTile(name: engine.names[1], index: 1,
                                       line1: engine.hands[1].count == 1 ? L("w.cards.one") : L("w.cards.n", engine.hands[1].count),
                                       line2: L("x.game", engine.score[1]),
                                       active: engine.current == 1 && engine.phase == .playing && engine.stage == .play)
                    VStack(spacing: 4) {
                        ZStack {
                            if let up = engine.upcard {
                                CardView(card: up, width: 44).rotationEffect(.degrees(90)).offset(x: 14)
                                if engine.stock.count > 1 { CardBackView(width: 44, emblem: "66") }
                            } else {
                                TrumpChip(suit: engine.trump, size: 44)
                            }
                        }
                        .frame(width: 96, height: 66)
                        Text(L("x.stock", engine.stock.count)).font(Theme.font(11, .bold)).foregroundStyle(Theme.muted)
                    }
                    .padding(8)
                    .frame(maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface.opacity(0.75)))
                    VStack(spacing: 4) {
                        Text(L("x.trump").uppercased()).font(.system(size: 9, weight: .heavy)).foregroundStyle(Theme.muted)
                        TrumpChip(suit: engine.trump, size: 40)
                        Text(engine.open ? L("x.open") : L("x.closed")).font(Theme.font(10, .bold))
                            .foregroundStyle(engine.open ? Theme.muted : Theme.gold).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(8)
                    .frame(maxWidth: 96, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface.opacity(0.75)))
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 10) {
                    TrickRow(plays: engine.trick, names: engine.names, winner: engine.stage == .collect ? engine.holder : nil, width: 72)
                    if engine.trick.isEmpty {
                        Text(L("s.hint.lead")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted.opacity(0.8))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TableFelt())
                VStack(spacing: 2) {
                    Text(engine.current == engine.human ? L("w.turn.you") : L("w.turn.playing", engine.names[engine.current]))
                        .font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                    Text(detailLine).font(Theme.font(13, .semibold)).foregroundStyle(myTurn ? Theme.gold : Theme.muted)
                        .lineLimit(1).minimumScaleFactor(0.75)
                    Text(L("x.yourPoints", engine.points[0], engine.score[0])).font(Theme.font(13, .bold)).foregroundStyle(Theme.ink)
                }
                PlayableHand(cards: engine.hands[0], playable: Set(engine.legal(for: 0)), active: myTurn) { engine.humanPlay($0) }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            if engine.phase != .playing {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { S66RulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.phase) { _, p in
            guard p == .gameOver, !reported else { return }
            reported = true
            onFinish(engine.winner == engine.human, engine.history.filter { $0.winner == engine.human }.count)
        }
        .onDisappear { engine.stop() }
    }

    private var detailLine: String {
        guard myTurn else { return engine.lastEvent ?? "" }
        let c = S66Bot.choose(for: engine.human, engine: engine, mistakes: false)
        if engine.trick.isEmpty && TrickKit.hasMarriage(c, in: engine.hands[0]) { return L("c.tip", L("x.tip.marriage", c.label)) }
        return L("c.tip", L("s.tip.play", c.label))
    }

    private var summary: some View {
        let over = engine.phase == .gameOver
        let rec = engine.history.last
        return VStack(spacing: 14) {
            if over {
                let won = engine.winner == engine.human
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
                Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else if let rec {
                Text(L("s.summary.title", engine.names[rec.winner])).font(Theme.display(30)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Text(L("x.summary.gp", rec.gamePoints)).font(Theme.font(14, .bold)).foregroundStyle(Theme.gold)
            }
            VStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { p in
                    HStack {
                        Text(engine.names[p]).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(L("s.points", rec?.points[p] ?? 0)).font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
                        Text(L("x.game", engine.score[p])).font(Theme.font(15, .heavy)).foregroundStyle(Theme.primary)
                            .frame(width: 90, alignment: .trailing).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p == 0 ? Theme.soft : Theme.bg))
                }
            }
            if over { Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle()) }
            else { Button(L("c.nextRound")) { withAnimation(.spring) { engine.nextHand() } }.buttonStyle(PrimaryButtonStyle()) }
        }
        .panel(padding: 20)
        .frame(maxWidth: 440)
    }
}
