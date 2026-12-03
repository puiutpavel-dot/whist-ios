import Foundation
import SwiftUI

/// Păcălici — scapi de cărți făcând perechi; cine rămâne la sfârșit cu Păcălici pierde.
///
/// 52 de cărți plus Păcălici. Fiecare își lasă jos perechile de aceeași valoare, apoi, pe rând,
/// trage o carte nevăzută din mâna jucătorului dinainte și lasă jos perechea, dacă a făcut una.
enum PacaliciRules {
    static let fool = Card(suit: .spades, rank: 15)
    static func isFool(_ c: Card) -> Bool { c.rank == 15 }

    /// Scoate perechile; întoarce ce rămâne și perechile scoase.
    static func strip(_ hand: [Card]) -> (left: [Card], pairs: [Card]) {
        var left: [Card] = []
        var pairs: [Card] = []
        for c in hand {
            if !isFool(c), let i = left.firstIndex(where: { $0.rank == c.rank }) {
                pairs.append(left.remove(at: i))
                pairs.append(c)
            } else {
                left.append(c)
            }
        }
        return (left, pairs)
    }
}

struct PacaliciPlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    var hand: [Card] = []
    /// A câta a scăpat de cărți (1 = primul); `nil` cât încă joacă.
    var place: Int? = nil
}

@MainActor
final class PacaliciEngine: ObservableObject {
    enum Phase: Equatable { case playing, gameOver }

    @Published private(set) var players: [PacaliciPlayer]
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var current = 0
    /// Ultima pereche lăsată jos.
    @Published private(set) var lastPair: [Card] = []
    /// Cartea pe care tocmai ai tras-o.
    @Published private(set) var lastDrawn: Card? = nil
    @Published private(set) var discarded = 0
    @Published private(set) var turns = 0
    @Published private(set) var loser: Int? = nil
    @Published private(set) var lastEvent: String? = nil

    let human = 0
    let speed: Double
    var frozen = false
    private var botTask: Task<Void, Never>?
    private var placed = 0

    static let botNames = ["Ana", "Mihai", "Ioana"]

    init(players count: Int = 3, speed: Double = 1.0) {
        self.speed = speed
        var list = [PacaliciPlayer(id: 0, name: L("name.you"), isHuman: true)]
        for i in 1..<max(2, min(4, count)) {
            list.append(PacaliciPlayer(id: i, name: Self.botNames[i - 1], isHuman: false))
        }
        var d = Suit.allCases.flatMap { s in (2...14).map { Card(suit: s, rank: $0) } }
        d.append(PacaliciRules.fool)
        d.shuffle()
        for (k, c) in d.enumerated() { list[k % list.count].hand.append(c) }
        var out = 0
        for i in list.indices {
            let r = PacaliciRules.strip(list[i].hand)
            list[i].hand = i == 0 ? Self.sortHand(r.left) : r.left.shuffled()
            out += r.pairs.count
        }
        players = list
        discarded = out
        current = Int.random(in: 0..<list.count)
        settle()
        if phase == .playing, players[current].hand.isEmpty { current = nextActive(after: current) }
        runBots()
    }

    static func sortHand(_ h: [Card]) -> [Card] {
        h.sorted { ($0.rank, $0.suit.rawValue) < ($1.rank, $1.suit.rawValue) }
    }

    var n: Int { players.count }
    var active: [Int] { players.indices.filter { !players[$0].hand.isEmpty } }
    var cardsInPlay: Int { discarded + players.reduce(0) { $0 + $1.hand.count } }

    private func nextActive(after p: Int) -> Int {
        for k in 1...n where !players[(p + k) % n].hand.isEmpty { return (p + k) % n }
        return p
    }

    /// De la cine trage jucătorul: cel dinaintea lui care mai are cărți.
    func source(for p: Int) -> Int? {
        for k in 1..<n where !players[(p - k + n) % n].hand.isEmpty { return (p - k + n) % n }
        return nil
    }

    func humanDraw(_ index: Int) {
        guard phase == .playing, current == human else { return }
        Haptics.tap()
        draw(index, by: human)
        runBots()
    }

    func stop() { botTask?.cancel() }

    private func draw(_ index: Int, by p: Int) {
        guard phase == .playing, p == current, let s = source(for: p), players[s].hand.indices.contains(index) else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            let c = players[s].hand.remove(at: index)
            lastDrawn = p == human ? c : nil
            lastPair = []
            if !PacaliciRules.isFool(c), let i = players[p].hand.firstIndex(where: { $0.rank == c.rank }) {
                lastPair = [players[p].hand.remove(at: i), c]
                discarded += 2
                lastEvent = L("p.event.pair", players[p].name, lastPair.map(\.label).joined(separator: " "))
            } else {
                players[p].hand.append(c)
                lastEvent = L("p.event.drew", players[p].name, players[s].name)
                if p == human && PacaliciRules.isFool(c) { lastEvent = L("p.event.fool") }
            }
            players[p].hand = p == human ? Self.sortHand(players[p].hand) : players[p].hand.shuffled()
        }
        if p == human && !frozen, let d = lastDrawn, PacaliciRules.isFool(d) { Haptics.warning() }
        turns += 1
        settle()
        guard phase == .playing else { return }
        if turns > 5000 {
            finish()
            return
        }
        current = nextActive(after: p)
    }

    /// Cine a rămas fără cărți a scăpat; când mai are cărți unul singur, el e Păcălici.
    private func settle() {
        for i in players.indices where players[i].hand.isEmpty && players[i].place == nil {
            placed += 1
            players[i].place = placed
        }
        if active.count <= 1 { finish() }
    }

    private func finish() {
        loser = players.firstIndex { $0.hand.contains(where: PacaliciRules.isFool) }
        phase = .gameOver
        if !frozen { loser == human ? Haptics.warning() : Haptics.success() }
    }

    @discardableResult
    func fastForward(maxSteps: Int = 20_000, until stop: (PacaliciEngine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            guard phase == .playing, let s = source(for: current) else { return stop(self) }
            draw(Int.random(in: 0..<players[s].hand.count), by: current)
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
            try? await Task.sleep(nanoseconds: UInt64(1.1 / max(speed, 0.25) * 1_000_000_000))
            if Task.isCancelled { return }
            let p = current
            guard phase == .playing, p != human, let s = source(for: p) else { return }
            draw(Int.random(in: 0..<players[s].hand.count), by: p)
        }
    }
}

// MARK: - Ecrane

extension Theme {
    static let pacalici = Color(hex: 0x8B5CF6)
    static let pacaliciGradient = [Color(hex: 0x7C3AED), Color(hex: 0x4C1D95), Color(hex: 0x1A0B36)]
}

struct PacaliciCardView: View {
    let card: Card
    var width: CGFloat = 64
    var glow = false

    var body: some View {
        if PacaliciRules.isFool(card) {
            let shape = RoundedRectangle(cornerRadius: width * 0.14, style: .continuous)
            ZStack {
                shape.fill(Theme.cardFace).shadow(color: .black.opacity(0.45), radius: width * 0.08, y: width * 0.05)
                shape.strokeBorder(glow ? Theme.gold : Theme.pacalici, lineWidth: glow ? 3 : 2)
                VStack(spacing: width * 0.05) {
                    Image(systemName: "theatermasks.fill").font(.system(size: width * 0.4, weight: .bold))
                    Text(verbatim: "PĂCĂLICI").font(.system(size: width * 0.17, weight: .black).width(.compressed))
                }
                .foregroundStyle(Theme.pacalici)
            }
            .frame(width: width, height: width * 1.42)
            .shadow(color: glow ? Theme.gold.opacity(0.6) : .clear, radius: 10)
            .accessibilityLabel("Păcălici")
        } else {
            CardView(card: card, width: width, glow: glow)
        }
    }
}

struct PacaliciArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        ZStack {
            CardView(card: Card(suit: .hearts, rank: 9), width: cardWidth).rotationEffect(.degrees(-16), anchor: .bottom).offset(x: -cardWidth * 0.5)
            CardView(card: Card(suit: .clubs, rank: 9), width: cardWidth).offset(y: -cardWidth * 0.08)
            PacaliciCardView(card: PacaliciRules.fool, width: cardWidth).rotationEffect(.degrees(16), anchor: .bottom).offset(x: cardWidth * 0.5)
        }
    }
}

struct PacaliciMenuView: View {
    @AppStorage("pacalici.players") private var playerCount = 3
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("pacalici.games") private var gamesPlayed = 0
    @AppStorage("pacalici.wins") private var gamesWon = 0
    @AppStorage("pacalici.fooled") private var fooled = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("p.title"), tagline: L("p.menu.tagline"), gradient: Theme.pacaliciGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("p.stat.escaped")), ("\(fooled)", L("p.stat.fooled"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { PacaliciArt(cardWidth: 60) }) {
            MenuLabel(L("w.menu.players"))
            Pills(options: [2, 3, 4], selection: $playerCount) { "\($0)" }
            Divider().overlay(Theme.line)
            MenuLabel(L("w.menu.speed"))
            Pills(options: [0.6, 1.0, 1.8], selection: $speed) {
                $0 < 0.9 ? L("w.speed.slow") : ($0 < 1.5 ? L("w.speed.normal") : L("w.speed.fast"))
            }
        }
        .fullScreenCover(isPresented: $playing) {
            PacaliciGameView(players: playerCount, speed: speed) { escaped in
                gamesPlayed += 1
                if escaped { gamesWon += 1 } else { fooled += 1 }
            }
        }
        .sheet(isPresented: $showRules) { PacaliciRulesView() }
    }
}

struct PacaliciRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("p.r.title"), color: Theme.pacalici, rules: [
            ("flag.checkered", L("p.r.goal.t"), L("p.r.goal.x")),
            ("rectangle.on.rectangle", L("p.r.start.t"), L("p.r.start.x")),
            ("hand.draw.fill", L("p.r.turn.t"), L("p.r.turn.x")),
            ("theatermasks.fill", L("p.r.end.t"), L("p.r.end.x")),
        ])
    }
}

struct PacaliciGameView: View {
    @StateObject private var engine: PacaliciEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool) -> Void
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(players: Int, speed: Double, onFinish: @escaping (Bool) -> Void) {
        _engine = StateObject(wrappedValue: PacaliciEngine(players: players, speed: speed))
        self.onFinish = onFinish
    }

    init(engine: PacaliciEngine) {
        _engine = StateObject(wrappedValue: engine)
        _reported = State(initialValue: true)
        onFinish = { _ in }
    }

    private var myTurn: Bool { engine.phase == .playing && engine.current == engine.human }

    var body: some View {
        ZStack {
            Theme.backdrop
            GeometryReader { geo in
                let compact = geo.size.height < 720
                VStack(spacing: compact ? 8 : 12) {
                    SimpleTopBar(title: L("p.title"), subtitle: L("p.discarded", engine.discarded / 2),
                                 onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                                 onRules: { showRules = true })
                    HStack(spacing: 6) {
                        ForEach(engine.players.dropFirst()) { p in
                            SimpleOpponentTile(name: p.name, index: p.id,
                                               line1: p.hand.isEmpty ? L("p.safe") : (p.hand.count == 1 ? L("w.cards.one") : L("w.cards.n", p.hand.count)),
                                               line2: "", active: engine.current == p.id && engine.phase == .playing)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    table(width: geo.size.width - 28, compact: compact)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(TableFelt())
                    VStack(spacing: 2) {
                        let p = engine.players[engine.current]
                        Text(p.isHuman ? L("w.turn.you") : L("w.turn.playing", p.name))
                            .font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(engine.lastEvent ?? L("p.hint")).font(Theme.font(13, .semibold))
                            .foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.75)
                    }
                    row(engine.players[engine.human].hand, width: geo.size.width - 28, cardW: compact ? 58 : 66, faceUp: true, onTap: nil)
                        .frame(height: (compact ? 58 : 66) * 1.42 + 14)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
            if engine.phase == .gameOver {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { PacaliciRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.phase) { _, p in
            guard p == .gameOver, !reported else { return }
            reported = true
            onFinish(engine.loser != engine.human)
        }
        .onDisappear { engine.stop() }
    }

    /// Sus: cărțile (nevăzute) din care tragi. Jos: ultima pereche lăsată pe masă.
    private func table(width: CGFloat, compact: Bool) -> some View {
        let src = engine.source(for: engine.current)
        return VStack(spacing: 10) {
            if myTurn, let s = src {
                Text(L("p.pick", engine.players[s].name)).font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                row(engine.players[s].hand, width: width - 24, cardW: compact ? 50 : 58, faceUp: false) { i in engine.humanDraw(i) }
                    .frame(height: (compact ? 50 : 58) * 1.42 + 8)
            } else if let s = src, engine.phase == .playing {
                Text(L("p.drawing", engine.players[engine.current].name, engine.players[s].name))
                    .font(Theme.font(13, .semibold)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            if !engine.lastPair.isEmpty {
                HStack(spacing: -14) {
                    ForEach(engine.lastPair) { c in CardView(card: c, width: compact ? 50 : 58) }
                }
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            } else if let d = engine.lastDrawn {
                PacaliciCardView(card: d, width: compact ? 50 : 58, glow: true).transition(.scale(scale: 0.7).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private func row(_ cards: [Card], width: CGFloat, cardW: CGFloat, faceUp: Bool, onTap: ((Int) -> Void)?) -> some View {
        let count = max(cards.count, 1)
        let fit = (width - CGFloat(count) * cardW) / CGFloat(max(count - 1, 1))
        let spacing = min(8, max(fit, 22 - cardW))
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { i, c in
                    Group {
                        if faceUp { PacaliciCardView(card: c, width: cardW, glow: c == engine.lastDrawn) } else { CardBackView(width: cardW, emblem: "P") }
                    }
                    .onTapGesture { onTap?(i) }
                }
            }
            .padding(.horizontal, 4)
            .frame(minWidth: width, alignment: .center)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: cards)
    }

    private var summary: some View {
        let fooled = engine.loser == engine.human
        return VStack(spacing: 14) {
            Image(systemName: fooled ? "theatermasks.fill" : "trophy.fill")
                .font(.system(size: 40, weight: .bold)).foregroundStyle(fooled ? Theme.pacalici : Theme.gold)
            Text(fooled ? L("p.summary.fooled") : L("p.summary.escaped")).font(Theme.display(34)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            VStack(spacing: 6) {
                ForEach(engine.players.sorted { ($0.place ?? 99) < ($1.place ?? 99) }) { p in
                    HStack {
                        AvatarView(name: p.name, index: p.id, size: 28)
                        Text(p.name).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(engine.loser == p.id ? "Păcălici" : L("p.place", p.place ?? 0))
                            .font(Theme.font(14, .heavy)).foregroundStyle(engine.loser == p.id ? Theme.pacalici : Theme.primary)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.isHuman ? Theme.soft : Theme.bg))
                }
            }
            Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .panel(padding: 20)
        .frame(maxWidth: 440)
    }
}
