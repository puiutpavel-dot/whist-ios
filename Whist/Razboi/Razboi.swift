import Foundation
import SwiftUI

/// Război — fiecare întoarce cartea de sus; cea mai mare le ia pe toate. La egalitate e „război”:
/// trei cărți cu fața în jos și una cu fața în sus. Câștigă cine strânge toate cărțile.
struct RazboiSettings {
    var players = 2
    /// 0 = până rămâne unul singur cu cărți; altfel, numărul de bătăi după care câștigă cine are mai multe.
    var limit = 100
    var speed = 1.0
}

struct RazboiPlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    /// Cartea de sus e ultima.
    var deck: [Card] = []
}

struct RazboiShown: Identifiable, Equatable {
    let card: Card
    let faceDown: Bool
    var id: Int { card.id }
}

@MainActor
final class RazboiEngine: ObservableObject {
    enum Phase: Equatable { case playing, gameOver }
    enum Stage: Equatable { case ready, reveal }

    @Published private(set) var players: [RazboiPlayer]
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var stage: Stage = .ready
    /// Cărțile puse pe masă de fiecare jucător în bătaia curentă.
    @Published private(set) var shown: [[RazboiShown]]
    /// Jucătorii aflați la egalitate.
    @Published private(set) var war: [Int] = []
    @Published private(set) var battles = 0
    @Published private(set) var wars = 0
    @Published private(set) var lastWinner: Int? = nil
    @Published private(set) var winner: Int? = nil
    @Published private(set) var lastEvent: String? = nil

    let human = 0
    let settings: RazboiSettings
    var frozen = false
    private var pot: [Card] = []

    static let botNames = ["Ana", "Mihai", "Ioana"]

    init(settings: RazboiSettings = RazboiSettings()) {
        self.settings = settings
        var list = [RazboiPlayer(id: 0, name: L("name.you"), isHuman: true)]
        for i in 1..<max(2, min(4, settings.players)) {
            list.append(RazboiPlayer(id: i, name: Self.botNames[i - 1], isHuman: false))
        }
        var d = Suit.allCases.flatMap { s in (2...14).map { Card(suit: s, rank: $0) } }.shuffled()
        // părți egale; ce rămâne se lasă deoparte
        let share = d.count / list.count
        for i in list.indices {
            list[i].deck = Array(d.suffix(share))
            d.removeLast(share)
        }
        players = list
        shown = Array(repeating: [], count: list.count)
    }

    var n: Int { players.count }
    var cardsInPlay: Int { pot.count + players.reduce(0) { $0 + $1.deck.count } }

    /// Un pas: întorci cărțile, continui războiul sau strângi cărțile câștigate.
    func step() {
        guard phase == .playing else { return }
        if stage == .reveal {
            collect()
            return
        }
        let pool = war.isEmpty ? Array(players.indices) : war
        let contenders = pool.filter { !players[$0].deck.isEmpty }
        if contenders.isEmpty {
            // cei aflați în război au rămas fără cărți: se trage la sorți
            finish(winner: war.randomElement() ?? 0)
            return
        }
        if contenders.count == 1 && !war.isEmpty {
            finish(winner: contenders[0])
            return
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            if !war.isEmpty {
                for p in contenders {
                    for _ in 0..<min(3, players[p].deck.count - 1) {
                        let c = players[p].deck.removeLast()
                        pot.append(c)
                        shown[p].append(RazboiShown(card: c, faceDown: true))
                    }
                }
            }
            var best = -1
            var top: [Int] = []
            for p in contenders {
                let c = players[p].deck.removeLast()
                pot.append(c)
                shown[p].append(RazboiShown(card: c, faceDown: false))
                if c.rank > best {
                    best = c.rank
                    top = [p]
                } else if c.rank == best {
                    top.append(p)
                }
            }
            battles += 1
            if top.count == 1 {
                finish(winner: top[0])
            } else {
                war = top
                wars += 1
                lastEvent = L("z.event.war")
                if !frozen { Haptics.warning() }
            }
        }
    }

    private func finish(winner w: Int) {
        lastWinner = w
        war = []
        stage = .reveal
        lastEvent = L("z.event.takes", players[w].name, pot.count)
        if w == human && !frozen { Haptics.tap() }
    }

    private func collect() {
        guard let w = lastWinner else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            players[w].deck.insert(contentsOf: pot.shuffled(), at: 0)
            pot = []
            shown = Array(repeating: [], count: n)
            lastWinner = nil
            stage = .ready
        }
        let alive = players.filter { !$0.deck.isEmpty }
        if alive.count == 1 {
            end(alive[0].id)
        } else if settings.limit > 0 && battles >= settings.limit {
            end(players.max { $0.deck.count < $1.deck.count }?.id ?? 0)
        } else if battles > 20_000 {
            end(players.max { $0.deck.count < $1.deck.count }?.id ?? 0)
        }
    }

    private func end(_ w: Int) {
        winner = w
        phase = .gameOver
        if w == human && !frozen { Haptics.success() }
    }

    @discardableResult
    func fastForward(maxSteps: Int = 200_000, until stop: (RazboiEngine) -> Bool) -> Bool {
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            if phase == .gameOver { return stop(self) }
            step()
        }
        return stop(self)
    }
}

// MARK: - Ecrane

extension Theme {
    static let razboi = Color(hex: 0x7C8B3A)
    static let razboiGradient = [Color(hex: 0x6B7A2E), Color(hex: 0x39451A), Color(hex: 0x141A08)]
}

struct RazboiArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        HStack(spacing: cardWidth * 0.2) {
            CardView(card: Card(suit: .spades, rank: 13), width: cardWidth).rotationEffect(.degrees(-8))
            CardView(card: Card(suit: .hearts, rank: 13), width: cardWidth).rotationEffect(.degrees(8))
        }
    }
}

struct RazboiMenuView: View {
    @AppStorage("razboi.players") private var playerCount = 2
    @AppStorage("razboi.limit") private var limit = 100
    @AppStorage("razboi.games") private var gamesPlayed = 0
    @AppStorage("razboi.wins") private var gamesWon = 0
    @AppStorage("razboi.wars") private var warsSeen = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("z.title"), tagline: L("z.menu.tagline"), gradient: Theme.razboiGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(warsSeen)", L("z.stat.wars"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { RazboiArt(cardWidth: 66) }) {
            MenuLabel(L("w.menu.players"))
            Pills(options: [2, 3, 4], selection: $playerCount) { "\($0)" }
            Divider().overlay(Theme.line)
            MenuLabel(L("z.menu.length"))
            Pills(options: [50, 100, 0], selection: $limit) { $0 == 0 ? L("z.menu.toEnd") : L("z.menu.battles", $0) }
            Text(L("z.menu.lengthText")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(isPresented: $playing) {
            RazboiGameView(settings: RazboiSettings(players: playerCount, limit: limit)) { won, wars in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                warsSeen += wars
            }
        }
        .sheet(isPresented: $showRules) { RazboiRulesView() }
    }
}

struct RazboiRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("z.r.title"), color: Theme.razboi, rules: [
            ("flag.checkered", L("z.r.goal.t"), L("z.r.goal.x")),
            ("rectangle.on.rectangle", L("z.r.turn.t"), L("z.r.turn.x")),
            ("flame.fill", L("z.r.war.t"), L("z.r.war.x")),
            ("trophy.fill", L("z.r.end.t"), L("z.r.end.x")),
        ])
    }
}

struct RazboiGameView: View {
    @StateObject private var engine: RazboiEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var auto = false
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: RazboiSettings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: RazboiEngine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: RazboiEngine) {
        _engine = StateObject(wrappedValue: engine)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            GeometryReader { geo in
                let w = min(86, (geo.size.width - 28 - CGFloat(engine.n - 1) * 10) / CGFloat(engine.n) - 16)
                VStack(spacing: 12) {
                    SimpleTopBar(title: L("z.battle", engine.battles),
                                 subtitle: engine.settings.limit > 0 ? L("z.menu.battles", engine.settings.limit) : L("z.menu.toEnd"),
                                 onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                                 onRules: { showRules = true })
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(engine.players) { p in column(p, width: w) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, 12)
                    .background(TableFelt())
                    Text(engine.lastEvent ?? L("z.hint")).font(Theme.font(16, .bold))
                        .foregroundStyle(engine.war.isEmpty ? Theme.ink : Theme.accent)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    HStack(spacing: 8) {
                        SimplePill(title: engine.stage == .reveal ? L("z.act.collect") : (engine.war.isEmpty ? L("z.act.flip") : L("z.act.war")),
                                   icon: engine.stage == .reveal ? "tray.and.arrow.down.fill" : "rectangle.portrait.on.rectangle.portrait.fill",
                                   enabled: !auto) { engine.step() }
                        SimplePill(title: L("z.act.auto"), icon: auto ? "pause.fill" : "play.fill", primary: false) { auto.toggle() }
                            .frame(maxWidth: 150)
                    }
                    .padding(.bottom, 10)
                }
                .padding(.horizontal, 14)
            }
            if engine.phase == .gameOver {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { RazboiRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .task(id: auto) {
            while auto && !Task.isCancelled && engine.phase == .playing {
                try? await Task.sleep(nanoseconds: 650_000_000)
                if Task.isCancelled || !auto { return }
                engine.step()
            }
        }
        .onChange(of: engine.phase) { _, p in
            guard p == .gameOver, !reported else { return }
            reported = true
            auto = false
            onFinish(engine.winner == engine.human, engine.wars)
        }
    }

    private func column(_ p: RazboiPlayer, width w: CGFloat) -> some View {
        let cards = engine.shown[p.id]
        let wins = engine.lastWinner == p.id
        return VStack(spacing: 8) {
            AvatarView(name: p.name, index: p.id, size: 30)
                .overlay(Circle().strokeBorder(Theme.gold, lineWidth: wins ? 3 : 0).padding(-3))
            Text(verbatim: p.name).font(Theme.font(13, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
            ZStack {
                if p.deck.isEmpty {
                    RoundedRectangle(cornerRadius: w * 0.14, style: .continuous)
                        .strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [4]))
                        .frame(width: w * 0.62, height: w * 0.62 * 1.42)
                } else {
                    CardBackView(width: w * 0.62, emblem: "R")
                }
            }
            Text(p.deck.count == 1 ? L("w.cards.one") : L("w.cards.n", p.deck.count))
                .font(Theme.font(12, .bold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
            VStack(spacing: -w * 1.42 * 0.72) {
                ForEach(cards) { s in
                    Group {
                        if s.faceDown { CardBackView(width: w, emblem: "R") } else { CardView(card: s.card, width: w, glow: wins && s == cards.last) }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }

    private var summary: some View {
        let won = engine.winner == engine.human
        return VStack(spacing: 14) {
            Image(systemName: won ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
            Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            VStack(spacing: 6) {
                ForEach(engine.players.sorted { $0.deck.count > $1.deck.count }) { p in
                    HStack {
                        AvatarView(name: p.name, index: p.id, size: 28)
                        Text(p.name).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(p.deck.count == 1 ? L("w.cards.one") : L("w.cards.n", p.deck.count))
                            .font(Theme.font(15, .heavy)).foregroundStyle(Theme.primary)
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
