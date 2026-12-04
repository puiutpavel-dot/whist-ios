import SwiftUI

// MARK: - Setări, culori

struct TintarSettings: Equatable {
    /// true = cu calculatorul (tu ai piesele albe și începi), false = doi jucători pe același telefon.
    var vsBot = true
    /// 0 ușor, 1 mediu, 2 greu.
    var level = 1
}

extension Theme {
    static let tintar = Color(hex: 0xC9A227)
    static let tintarGradient = [Color(hex: 0x8A6A12), Color(hex: 0x4A360B), Color(hex: 0x171004)]
    static let tintarLight = Color(hex: 0xF4E9D0)
    static let tintarDark = Color(hex: 0xD3122A)

    static func tintarPiece(_ player: Int) -> Color { player == 0 ? tintarLight : tintarDark }
}

// MARK: - Partida pe ecran

@MainActor
final class TintarEngine: ObservableObject {
    @Published private(set) var state = TintarState()
    @Published private(set) var lastPoint: Int?
    @Published private(set) var selected: Int?
    @Published private(set) var thinking = false

    let settings: TintarSettings
    let human = 0

    init(settings: TintarSettings = TintarSettings()) {
        self.settings = settings
    }

    var outcome: TintarOutcome { state.outcome }
    var isOver: Bool { state.outcome != .ongoing }
    var botTurn: Bool { settings.vsBot && !isOver && state.turn != human }
    /// Se schimbă la fiecare mutare și la fiecare piesă de luat; ecranul pornește robotul după el.
    var stepID: Int { state.plies * 2 + (state.mustRemove ? 1 : 0) }

    /// Punctele pe care jucătorul la rând le poate atinge acum (pentru evidențiere).
    var targets: Set<Int> {
        guard !isOver, !botTurn, !thinking else { return [] }
        if state.mustRemove { return Set(state.removable()) }
        if state.placing { return [] }
        if let s = selected { return Set(state.destinations(from: s)) }
        return []
    }

    func tap(_ p: Int) {
        guard !isOver, !botTurn, !thinking, state.board.indices.contains(p) else { return }
        let me = state.turn
        if state.mustRemove {
            if state.removable().contains(p) { apply(.remove(p)) }
            return
        }
        if state.placing {
            if state.board[p] == -1 { apply(.place(p)) }
            return
        }
        if state.board[p] == me {
            if selected == p { selected = nil } else if !state.destinations(from: p).isEmpty { selected = p }
            return
        }
        if let from = selected, state.board[p] == -1, state.destinations(from: from).contains(p) {
            apply(.move(from, p))
        }
    }

    /// Mutarea robotului, calculată în afara firului principal ca ecranul să nu se blocheze.
    func playBot() async {
        guard botTurn, !thinking else { return }
        thinking = true
        let snapshot = state
        let level = settings.level
        let move = await Task.detached(priority: .userInitiated) { () -> TintarMove? in
            var rng = SystemRandomNumberGenerator()
            return TintarBot.choose(snapshot, level: level, using: &rng)
        }.value
        thinking = false
        guard let move, state == snapshot else { return }
        apply(move)
    }

    private func apply(_ move: TintarMove) {
        state.apply(move)
        selected = nil
        switch move {
        case .place(let p): lastPoint = p
        case .move(_, let to): lastPoint = to
        case .remove: lastPoint = nil
        }
    }

    /// Pentru capturi: mijloc de partidă, cu o piesă aleasă.
    static func demo() -> TintarEngine {
        let e = TintarEngine(settings: TintarSettings(vsBot: true, level: 2))
        var s = TintarState()
        for p in [0, 1, 9, 11, 19, 6, 14] { s.board[p] = 0 }
        for p in [2, 3, 5, 13, 15, 17, 23] { s.board[p] = 1 }
        s.hand = [0, 0]
        s.turn = 0
        s.plies = 22
        e.state = s
        e.selected = 9
        e.lastPoint = 17
        return e
    }
}

// MARK: - Meniul

struct TintarMenuView: View {
    @AppStorage("tintar.vsBot") private var vsBot = true
    @AppStorage("tintar.level") private var level = 1
    @AppStorage("tintar.games") private var gamesPlayed = 0
    @AppStorage("tintar.wins") private var gamesWon = 0
    @AppStorage("tintar.draws") private var gamesDrawn = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("tn.title"), tagline: L("tn.menu.tagline"), gradient: Theme.tintarGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(gamesDrawn)", L("xo.stat.draws"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { TintarArt(size: 150) }) {
            MenuLabel(L("xo.menu.mode"))
            Pills(options: [true, false], selection: $vsBot) { $0 ? L("xo.mode.bot") : L("xo.mode.two") }
            if vsBot {
                Divider().overlay(Theme.line)
                MenuLabel(L("xo.menu.level"))
                Pills(options: [0, 1, 2], selection: $level) { L("xo.level.\($0)") }
            }
            Text(vsBot ? L("tn.menu.botText") : L("tn.menu.twoText"))
                .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(isPresented: $playing) {
            TintarGameView(settings: TintarSettings(vsBot: vsBot, level: level)) { outcome in
                // statisticile țin doar partidele cu calculatorul
                gamesPlayed += 1
                if outcome == .win(0) { gamesWon += 1 }
                if outcome == .draw { gamesDrawn += 1 }
            }
        }
        .sheet(isPresented: $showRules) { TintarRulesView() }
    }
}

struct TintarRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("tn.r.title"), color: Theme.tintar, rules: [
            ("flag.checkered", L("tn.r.goal.t"), L("tn.r.goal.x")),
            ("plus.circle.fill", L("tn.r.place.t"), L("tn.r.place.x")),
            ("arrow.left.and.right", L("tn.r.move.t"), L("tn.r.move.x")),
            ("line.3.horizontal", L("tn.r.mill.t"), L("tn.r.mill.x")),
            ("arrow.up.right", L("tn.r.fly.t"), L("tn.r.fly.x")),
            ("trophy.fill", L("tn.r.end.t"), L("tn.r.end.x")),
        ])
    }
}

// MARK: - Tabla

enum TintarLayout {
    /// Poziția unui punct pe o grilă de 7 × 7 (0…6 pe fiecare axă).
    static func grid(_ p: Int) -> (x: Int, y: Int) {
        let k = p / 8
        let lo = k, hi = 6 - k
        switch p % 8 {
        case 0: return (lo, lo)
        case 1: return (3, lo)
        case 2: return (hi, lo)
        case 3: return (hi, 3)
        case 4: return (hi, hi)
        case 5: return (3, hi)
        case 6: return (lo, hi)
        default: return (lo, 3)
        }
    }

    static func point(_ p: Int, side: CGFloat) -> CGPoint {
        let margin = side * 0.08
        let unit = (side - 2 * margin) / 6
        let g = grid(p)
        return CGPoint(x: margin + CGFloat(g.x) * unit, y: margin + CGFloat(g.y) * unit)
    }

    /// Liniile tablei: trei pătrate și patru legături între mijloacele laturilor.
    static func lines(side: CGFloat) -> Path {
        var path = Path()
        for ring in 0..<3 {
            let b = ring * 8
            path.move(to: point(b, side: side))
            for i in [2, 4, 6] { path.addLine(to: point(b + i, side: side)) }
            path.closeSubpath()
        }
        for i in [1, 3, 5, 7] {
            path.move(to: point(i, side: side))
            path.addLine(to: point(i + 16, side: side))
        }
        return path
    }
}

/// Desenul din meniu: tabla cu câteva piese.
struct TintarArt: View {
    var size: CGFloat = 140
    private let light: Set<Int> = [0, 1, 2, 11, 21]
    private let dark: Set<Int> = [5, 9, 13, 17, 19]

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.1, style: .continuous).fill(.black.opacity(0.28))
            TintarLayout.lines(side: size).stroke(.white.opacity(0.45), lineWidth: max(1.5, size * 0.014))
            ForEach(0..<24, id: \.self) { p in
                if light.contains(p) || dark.contains(p) {
                    Circle()
                        .fill(light.contains(p) ? Theme.tintarLight : Theme.tintarDark)
                        .frame(width: size * 0.11, height: size * 0.11)
                        .position(TintarLayout.point(p, side: size))
                }
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-5))
    }
}

private struct TintarBoard: View {
    @ObservedObject var engine: TintarEngine

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let unit = side * 0.84 / 6
            let piece = min(unit * 0.66, 40)
            let targets = engine.targets
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.surface)
                RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.line, lineWidth: 1)
                TintarLayout.lines(side: side).stroke(Color.white.opacity(0.32), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
                ForEach(0..<24, id: \.self) { p in
                    let owner = engine.state.board[p]
                    let target = targets.contains(p)
                    Button { engine.tap(p) } label: {
                        ZStack {
                            if owner >= 0 {
                                Circle().fill(Theme.tintarPiece(owner))
                                    .overlay(Circle().strokeBorder(.black.opacity(0.25), lineWidth: 1.5))
                                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                                    .frame(width: piece, height: piece)
                                if engine.selected == p {
                                    Circle().strokeBorder(Theme.gold, lineWidth: 3).frame(width: piece + 10, height: piece + 10)
                                } else if target {
                                    // piesă a adversarului care poate fi luată
                                    Circle().strokeBorder(Theme.gold, style: StrokeStyle(lineWidth: 3, dash: [5, 4]))
                                        .frame(width: piece + 10, height: piece + 10)
                                } else if engine.lastPoint == p {
                                    Circle().strokeBorder(.white.opacity(0.7), lineWidth: 2).frame(width: piece + 8, height: piece + 8)
                                }
                            } else if target {
                                Circle().fill(Theme.primary).frame(width: piece * 0.5, height: piece * 0.5)
                            } else {
                                Circle().fill(Color(hex: 0x6F6F7C)).frame(width: 11, height: 11)
                            }
                        }
                        .frame(width: max(unit * 0.95, 36), height: max(unit * 0.95, 36))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .position(TintarLayout.point(p, side: side))
                    .accessibilityLabel(Text(verbatim: "\(p + 1)"))
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: engine.state)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

// MARK: - Ecranul de joc

struct TintarGameView: View {
    @StateObject private var engine: TintarEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (TintarOutcome) -> Void
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false
    private let frozen: Bool

    init(settings: TintarSettings, onFinish: @escaping (TintarOutcome) -> Void) {
        _engine = StateObject(wrappedValue: TintarEngine(settings: settings))
        self.onFinish = onFinish
        frozen = false
    }

    /// Pentru capturi: o poziție pregătită, fără mutări automate.
    init(engine: TintarEngine) {
        _engine = StateObject(wrappedValue: engine)
        onFinish = { _ in }
        frozen = true
    }

    private var vsBot: Bool { engine.settings.vsBot }
    private var subtitle: String {
        vsBot ? L("xo.mode.bot") + " · " + L("xo.level.\(engine.settings.level)") : L("xo.mode.two")
    }

    private func name(_ player: Int) -> String {
        if vsBot { return player == engine.human ? L("name.you") : L("xo.bot") }
        return L("tn.p.\(player)")
    }

    private var status: String {
        let s = engine.state
        if engine.isOver { return "" }
        if engine.botTurn || engine.thinking { return L("xo.turn.bot") }
        let text: String
        if s.mustRemove {
            text = L("tn.st.remove")
        } else if s.placing {
            text = L("tn.st.place", s.hand[s.turn])
        } else if s.flying(s.turn) {
            text = L("tn.st.fly")
        } else {
            text = L("tn.st.move")
        }
        return vsBot ? text : L("tn.st.who", name(s.turn), text)
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 12) {
                SimpleTopBar(title: L("tn.title"), subtitle: subtitle,
                             onClose: { if engine.isOver || engine.state.plies == 0 { dismiss() } else { confirmQuit = true } },
                             onRules: { showRules = true })
                HStack(spacing: 8) {
                    side(0)
                    side(1)
                }
                Spacer(minLength: 0)
                TintarBoard(engine: engine)
                Spacer(minLength: 0)
                Text(status).font(Theme.font(16, .bold))
                    .foregroundStyle(engine.state.mustRemove && !engine.botTurn ? Theme.gold : Theme.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.75)
                    .frame(minHeight: 44)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 14)

            if engine.isOver {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.isOver)
        .sheet(isPresented: $showRules) { TintarRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .task(id: engine.stepID) {
            guard !frozen, engine.botTurn else { return }
            try? await Task.sleep(nanoseconds: 500_000_000)
            if Task.isCancelled { return }
            await engine.playBot()
        }
        .onChange(of: engine.outcome) { _, o in
            guard o != .ongoing, !reported, !frozen else { return }
            reported = true
            if o == .win(engine.human) || !vsBot { Haptics.success() } else { Haptics.warning() }
            if vsBot { onFinish(o) }
        }
    }

    /// Căsuța unui jucător: culoarea, numele, piesele din mână și de pe tablă.
    private func side(_ player: Int) -> some View {
        let s = engine.state
        let active = !engine.isOver && s.turn == player
        return HStack(spacing: 10) {
            Circle().fill(Theme.tintarPiece(player))
                .overlay(Circle().strokeBorder(.black.opacity(0.25), lineWidth: 1))
                .frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(name(player)).font(Theme.font(14, .bold)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(s.hand[player] > 0 ? L("tn.inhand", s.hand[player]) : L("tn.onboard", s.count(player)))
                    .font(Theme.font(12, .medium)).foregroundStyle(Theme.muted)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(active ? Theme.gold : Theme.line, lineWidth: active ? 2 : 1))
    }

    private var summary: some View {
        let o = engine.outcome
        let won = o == .win(engine.human) || (!vsBot && o != .draw)
        let text: String
        switch o {
        case .draw: text = L("tn.end.draw")
        case .win(let w): text = vsBot ? (w == engine.human ? L("tn.end.you") : L("tn.end.bot")) : L("tn.end.mark", name(w))
        case .ongoing: text = ""
        }
        return VStack(spacing: 14) {
            Image(systemName: won ? "trophy.fill" : "flag.checkered")
                .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
            Text(won && vsBot ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            Text(text).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink.opacity(0.85))
                .multilineTextAlignment(.center)
            Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .panel(padding: 20)
        .frame(maxWidth: 440)
    }
}
