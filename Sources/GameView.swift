import SwiftUI
import QuartzCore

// MARK: - Modelul ecranului (ceasul jocului)

@MainActor
final class WallGameModel: NSObject, ObservableObject {
    /// Crește la fiecare cadru, ca terenul să fie redesenat.
    @Published private(set) var frame = 0
    @Published private(set) var phase: WallEngine.Phase = .aiming
    @Published var aim: Double?
    @Published var fast = false
    private(set) var engine: WallEngine
    /// Meciul zilei nu atinge progresul din campanie; ține doar șirul de zile câștigate.
    let daily: Bool

    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private let frozen: Bool

    init(match: WallMatch, daily: Bool = false, seed: UInt64? = nil, frozen: Bool = false) {
        engine = WallEngine(match: match, seed: seed)
        self.daily = daily
        self.frozen = frozen
        super.init()
        phase = engine.phase
    }

    func start() {
        guard link == nil, !frozen else { return }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    func stop() {
        link?.invalidate()
        link = nil
        last = 0
    }

    func restart(match: WallMatch) {
        engine = WallEngine(match: match)
        phase = engine.phase
        aim = nil
        fast = false
        frame &+= 1
    }

    func shoot() {
        guard let a = aim, engine.phase == .aiming else { aim = nil; return }
        aim = nil
        engine.shoot(angle: a)
        phase = engine.phase
        Haptics.tap()
    }

    /// Pentru capturi: schimbă starea motorului și o arată pe ecran.
    func show(_ change: (WallEngine) -> Void) {
        change(engine)
        phase = engine.phase
        frame &+= 1
    }

    @objc private func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        let dt = last == 0 ? 1.0 / 60 : min(0.05, now - last)
        last = now
        engine.advance(dt * (fast ? 3 : 1))
        if engine.phase != phase {
            phase = engine.phase
            if phase != .flying { fast = false }
            if phase == .won {
                if daily { WallDaily.recordWin() } else { WallProgress.record(engine.match, stars: engine.stars) }
                Haptics.success()
            } else if phase == .lost {
                Haptics.warning()
            }
        }
        frame &+= 1
    }
}

// MARK: - Ecranul de joc

struct WallGameView: View {
    @StateObject private var model: WallGameModel
    @Environment(\.dismiss) private var dismiss
    @State private var confirmQuit = false
    @State private var showRules = false

    init(match: WallMatch, daily: Bool = false) {
        _model = StateObject(wrappedValue: WallGameModel(match: match, daily: daily))
    }

    /// Pentru capturi: meci cu sămânță fixă, oprit. `progress` arată o parte din zid spartă; `won` arată finalul.
    init(match: WallMatch, seed: UInt64, aim: Double?, progress: Double, won: Bool = false) {
        let m = WallGameModel(match: match, seed: seed, frozen: true)
        m.show { e in
            e.showProgress(progress)
            if won { e.showWon() }
        }
        m.aim = aim
        _model = StateObject(wrappedValue: m)
    }

    private var engine: WallEngine { model.engine }
    private var match: WallMatch { engine.match }
    private var finished: Bool { model.phase == .won || model.phase == .lost }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 10) {
                TopBar(title: model.daily ? L("wd.title") : WallText.stage(match),
                       subtitle: model.daily ? "\(match.year) · \(WallText.stage(match))"
                                             : "\(match.year) · \(WallText.hosts(engine.edition))",
                       onClose: { if finished || engine.shots == 0 { dismiss() } else { confirmQuit = true } },
                       onRules: { showRules = true })
                scoreboard
                GeometryReader { geo in
                    let w = min(geo.size.width, geo.size.height * WallEngine.width / WallEngine.height)
                    let h = w * WallEngine.height / WallEngine.width
                    WallField(model: model)
                        .frame(width: w, height: h)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                footer
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)

            if finished {
                Color.black.opacity(0.6).ignoresSafeArea()
                WallResultCard(engine: engine, daily: model.daily,
                               onNext: nextAction,
                               onRetry: { model.restart(match: match) },
                               onMenu: { dismiss() })
                    .padding(.horizontal, 22)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: finished)
        .onAppear { model.start() }
        .onDisappear { model.stop() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .sheet(isPresented: $showRules) { WallRulesView() }
        .preferredColorScheme(.dark)
    }

    /// Trecerea la meciul următor din ediție, doar în campanie și doar după o victorie.
    private var nextAction: (() -> Void)? {
        guard !model.daily, engine.phase == .won, let m = WallMatches.next(after: match) else { return nil }
        return { model.restart(match: m) }
    }

    private var scoreboard: some View {
        let score = engine.score
        let minute = engine.minute
        return VStack(spacing: 6) {
            WallScoreboard(match: match, home: score.home, away: score.away, minute: minute, compact: true)
            // ultimul gol, ca pe o tabelă de stadion
            Group {
                if let g = match.lastGoal(atMinute: minute) {
                    Label {
                        Text(verbatim: "\(g.minute)'  \(WallText.scorer(g, in: match))")
                    } icon: {
                        Image(systemName: "soccerball")
                    }
                    .foregroundStyle(Theme.ink.opacity(0.85))
                } else {
                    Text(L("wb.kickoff")).foregroundStyle(Theme.muted)
                }
            }
            .font(Theme.font(12, .semibold))
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(height: 16)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(Theme.font(13, .bold)).foregroundStyle(Theme.ink)
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(Capsule().fill(Theme.raised))
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
    }

    private var footer: some View {
        VStack(spacing: 6) {
            if engine.shots == 0, model.phase == .aiming {
                Text(L("wb.hint")).font(Theme.font(12, .medium)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
            }
            HStack(spacing: 8) {
                chip("soccerball", "×\(engine.nextBallCount)")
                chip("square.stack.3d.up.fill", L("wb.hud.wave", engine.wavesSpawned, engine.totalWaves))
                Button { model.fast.toggle() } label: {
                    Label(L("wb.fast"), systemImage: model.fast ? "forward.fill" : "forward")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(model.fast ? Theme.onPrimary : Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(model.fast ? Theme.primary : Theme.raised))
                        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(model.phase != .flying)
                .opacity(model.phase == .flying ? 1 : 0.45)
            }
        }
    }
}

// MARK: - Rezultatul

private struct WallResultCard: View {
    let engine: WallEngine
    let daily: Bool
    let onNext: (() -> Void)?
    let onRetry: () -> Void
    let onMenu: () -> Void

    private var won: Bool { engine.phase == .won }
    private var match: WallMatch { engine.match }

    var body: some View {
        let score = engine.score
        let goals = won ? match.goals : match.goals(untilMinute: engine.minute)
        return VStack(spacing: 14) {
            if won {
                WallStars(count: engine.stars, size: 28)
                Text(L("wb.won.title")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 32, weight: .bold)).foregroundStyle(Theme.red)
                Text(L("wb.lost.title")).font(Theme.display(34)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                GoldTag(text: "\(match.year) · \(WallText.stage(match))")
                WallScoreboard(match: match, home: score.home, away: score.away, minute: won ? nil : engine.minute)
                // prelungiri sau lovituri de departajare, pe un rând întreg
                if won, let note = WallText.note(match) {
                    Text(note).font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !goals.isEmpty { WallGoalList(match: match, goals: goals) }
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.raised))

            if won, daily {
                Label(L("wd.streak", WallDaily.streak), systemImage: "flame.fill")
                    .font(Theme.font(15, .bold)).foregroundStyle(Theme.gold)
            }
            if !won {
                Text(L("wb.lost.text")).font(Theme.font(14, .medium)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                if let onNext {
                    Button(L("wb.next"), action: onNext).buttonStyle(PrimaryButtonStyle())
                    Button(L("wb.again"), action: onRetry).buttonStyle(SecondaryButtonStyle())
                } else if won, daily {
                    Button(L("wd.back"), action: onMenu).buttonStyle(PrimaryButtonStyle())
                } else {
                    Button(L("wb.again"), action: onRetry).buttonStyle(PrimaryButtonStyle())
                }
                if !(won && daily) {
                    Button(L(daily ? "wd.back" : "wb.menu"), action: onMenu)
                        .font(Theme.font(15, .bold)).foregroundStyle(Theme.muted)
                        .padding(.top, 2)
                }
            }
        }
        .frame(maxWidth: 420)
        .panel(padding: 20)
    }
}

/// Marcatorii meciului, pe două coloane: gazdele în stânga, oaspeții în dreapta.
struct WallGoalList: View {
    let match: WallMatch
    let goals: [WallMatch.Goal]

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            column(goals.filter { $0.home }, alignment: .leading)
            column(goals.filter { !$0.home }, alignment: .trailing)
        }
        .padding(.top, 2)
    }

    private func column(_ list: [WallMatch.Goal], alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, g in
                Text(verbatim: "\(g.minute)'  \(WallText.scorer(g, in: match))")
                    .font(Theme.font(12, .medium)).foregroundStyle(Theme.ink.opacity(0.8))
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}
