import SwiftUI
import QuartzCore

// MARK: - Culori, nume, steaguri

extension Theme {
    static let wall = Color(hex: 0x2FB36B)
    /// Culorile cartonașului din meniul principal: verde de gazon, spre albastru de noapte.
    static let wallGradient = [Color(hex: 0x1E8F5A), Color(hex: 0x0E4A4A), Color(hex: 0x06131F)]
}

enum WallText {
    /// Numele echipei în limba telefonului. Țările actuale vin din sistem; echipele istorice au text propriu.
    static func team(_ code: String) -> String {
        switch code {
        case "ENG": return L("wb.team.eng")
        case "FRG": return L("wb.team.frg")
        case "TCH": return L("wb.team.tch")
        default: return Locale.current.localizedString(forRegionCode: code) ?? code
        }
    }

    static func flag(_ code: String) -> String {
        switch code {
        case "ENG": return "🏴󠁧󠁢󠁥󠁮󠁧󠁿"
        case "FRG": return "🇩🇪"
        case "TCH": return ""
        default:
            var s = ""
            for u in code.uppercased().unicodeScalars {
                guard let r = UnicodeScalar(127_397 + u.value) else { return "" }
                s.unicodeScalars.append(r)
            }
            return s
        }
    }

    static func hosts(_ e: WallEdition) -> String {
        e.hosts.map(team).joined(separator: " · ")
    }

    static func hostFlags(_ e: WallEdition) -> String {
        e.hosts.map(flag).joined(separator: " ")
    }

    /// „Uruguay 4–2 Argentina”
    static func finalLine(_ e: WallEdition) -> String {
        "\(team(e.champion)) \(e.score) \(team(e.runnerUp))"
    }

    static func finalNote(_ e: WallEdition) -> String? {
        switch e.extra {
        case .none: return nil
        case .extraTime: return L("wb.fact.aet")
        case .penalties(let p): return L("wb.fact.pens", p)
        case .finalGroup: return L("wb.fact.group")
        }
    }
}

// MARK: - Modelul ecranului (ceasul jocului)

@MainActor
final class WallGameModel: NSObject, ObservableObject {
    /// Crește la fiecare cadru, ca terenul să fie redesenat.
    @Published private(set) var frame = 0
    @Published private(set) var phase: WallEngine.Phase = .aiming
    @Published var aim: Double?
    @Published var fast = false
    private(set) var engine: WallEngine

    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private let frozen: Bool

    init(level: Int, seed: UInt64? = nil, frozen: Bool = false) {
        engine = WallEngine(level: level, seed: seed)
        self.frozen = frozen
        super.init()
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

    func restart(level: Int) {
        engine = WallEngine(level: level)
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
    }

    @objc private func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        let dt = last == 0 ? 1.0 / 60 : min(0.05, now - last)
        last = now
        engine.advance(dt * (fast ? 3 : 1))
        if engine.phase != phase {
            phase = engine.phase
            if phase != .flying { fast = false }
            if phase == .won { WallProgress.record(level: engine.level, stars: engine.stars) }
        }
        frame &+= 1
    }
}

// MARK: - Meniul jocului

private struct WallLevelRef: Identifiable {
    let id: Int
}

struct WallMenuView: View {
    @State private var stars = WallProgress.stars
    @State private var playing: WallLevelRef?
    @State private var showRules = false

    private var done: Int { stars.filter { $0 > 0 }.count }
    private var nextLevel: Int { min(WallEngine.levelCount - 1, stars.firstIndex(of: 0) ?? 0) }

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                VStack(spacing: 20) {
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(LinearGradient(colors: Theme.wallGradient, startPoint: .topTrailing, endPoint: .bottomLeading))
                        WallArt(cell: 26)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .padding(.trailing, 28).padding(.top, 32)
                        VStack(alignment: .leading, spacing: 6) {
                            GoldTag(text: L("w.menu.new.tag"))
                            Text(verbatim: L("wb.title")).font(Theme.display(54)).foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Text(L("wb.menu.tagline")).font(Theme.font(15, .semibold)).foregroundStyle(.white.opacity(0.85))
                                .frame(maxWidth: 240, alignment: .leading)
                        }
                        .padding(20)
                    }
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .padding(.top, 8)

                    VStack(spacing: 12) {
                        Button(L("wb.menu.play", String(WallEdition.all[nextLevel].year))) {
                            playing = WallLevelRef(id: nextLevel)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        Button(L("w.menu.rules")) { showRules = true }.buttonStyle(SecondaryButtonStyle())
                    }

                    HStack(spacing: 12) {
                        stat("\(done)/\(WallEngine.levelCount)", L("wb.stat.levels"))
                        stat("\(stars.reduce(0, +))/\(WallEngine.levelCount * 3)", L("wb.stat.stars"))
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text(L("wb.menu.editions")).font(Theme.display(22)).foregroundStyle(Theme.ink)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                            ForEach(0..<WallEngine.levelCount, id: \.self) { i in
                                let open = WallProgress.isUnlocked(i, in: stars)
                                Button { playing = WallLevelRef(id: i) } label: {
                                    WallLevelCell(edition: WallEdition.all[i], stars: stars[i], open: open)
                                }
                                .buttonStyle(.plain)
                                .disabled(!open)
                            }
                        }
                    }
                    .panel(padding: 16)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
        .fullScreenCover(item: $playing, onDismiss: { stars = WallProgress.stars }) { ref in
            WallGameView(level: ref.id)
        }
        .sheet(isPresented: $showRules) { WallRulesView() }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.display(30)).foregroundStyle(Theme.ink)
            Text(label.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .panel(padding: 14)
    }
}

private struct WallLevelCell: View {
    let edition: WallEdition
    let stars: Int
    let open: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: String(edition.year)).font(Theme.display(26))
                .foregroundStyle(open ? Theme.ink : Theme.muted)
            Text(verbatim: WallText.hostFlags(edition)).font(.system(size: 16))
                .lineLimit(1).minimumScaleFactor(0.6)
                .opacity(open ? 1 : 0.4)
            if open {
                WallStars(count: stars, size: 11)
            } else {
                Image(systemName: "lock.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(open ? Theme.raised : Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(stars > 0 ? Theme.gold.opacity(0.6) : Theme.line, lineWidth: 1))
        .accessibilityLabel(Text(verbatim: "\(edition.year), \(WallText.hosts(edition))"))
    }
}

struct WallStars: View {
    let count: Int
    var size: CGFloat = 14
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < count ? Theme.gold : Theme.muted.opacity(0.6))
            }
        }
    }
}

struct WallRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("wb.r.title"), color: Theme.wall, rules: [
            ("scope", L("wb.r.aim.t"), L("wb.r.aim.x")),
            ("square.grid.3x3.fill", L("wb.r.wall.t"), L("wb.r.wall.x")),
            ("plus.circle.fill", L("wb.r.bonus.t"), L("wb.r.bonus.x")),
            ("trophy.fill", L("wb.r.end.t"), L("wb.r.end.x")),
        ])
    }
}

/// Desenul din meniu: o bucată de zid cu numere și o minge.
struct WallArt: View {
    var cell: CGFloat = 26
    private let rows: [[Int]] = [[7, 0, 12, 9], [0, 5, 8, 0], [3, 0, 0, 6]]

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 3) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, hp in
                        RoundedRectangle(cornerRadius: cell * 0.22, style: .continuous)
                            .fill(hp == 0 ? Color.clear : WallPalette.brick(Double(hp) / 12))
                            .frame(width: cell, height: cell)
                            .overlay {
                                if hp > 0 {
                                    Text(verbatim: "\(hp)").font(.system(size: cell * 0.42, weight: .heavy)).foregroundStyle(.white)
                                }
                            }
                    }
                }
            }
            // mingea, pe rândul de sub zid
            Image(systemName: "soccerball")
                .font(.system(size: cell * 0.8, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                .frame(width: cell, height: cell)
                .padding(.trailing, cell + 3)
        }
        .rotationEffect(.degrees(-6))
    }
}

enum WallPalette {
    /// Culoarea unei cărămizi după cât de „grea” e (0 = aproape spartă, 1 = cea mai tare din zid).
    static func brick(_ t: Double) -> Color {
        let stops: [(Double, Double, Double)] = [
            (0.13, 0.72, 0.62),   // turcoaz
            (0.24, 0.55, 0.92),   // albastru
            (0.56, 0.40, 0.93),   // violet
            (0.93, 0.33, 0.45),   // roșu
        ]
        let x = min(0.999, max(0, t)) * Double(stops.count - 1)
        let i = Int(x)
        let f = x - Double(i)
        let a = stops[i], b = stops[i + 1]
        return Color(red: a.0 + (b.0 - a.0) * f, green: a.1 + (b.1 - a.1) * f, blue: a.2 + (b.2 - a.2) * f)
    }
}

// MARK: - Ecranul de joc

struct WallGameView: View {
    @StateObject private var model: WallGameModel
    @Environment(\.dismiss) private var dismiss
    @State private var level: Int
    @State private var confirmQuit = false
    @State private var showRules = false

    init(level: Int) {
        _level = State(initialValue: level)
        _model = StateObject(wrappedValue: WallGameModel(level: level))
    }

    /// Pentru capturi: nivel cu sămânță fixă, oprit, cu linia de țintire desenată.
    init(level: Int, seed: UInt64, aim: Double) {
        _level = State(initialValue: level)
        let m = WallGameModel(level: level, seed: seed, frozen: true)
        m.aim = aim
        _model = StateObject(wrappedValue: m)
    }

    private var engine: WallEngine { model.engine }
    private var finished: Bool { model.phase == .won || model.phase == .lost }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 12) {
                SimpleTopBar(title: String(engine.edition.year),
                             subtitle: WallText.hosts(engine.edition),
                             onClose: { if finished { dismiss() } else { confirmQuit = true } },
                             onRules: { showRules = true })
                hud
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
                Color.black.opacity(0.55).ignoresSafeArea()
                WallResultCard(engine: engine,
                               onNext: engine.phase == .won && level + 1 < WallEngine.levelCount ? { play(level + 1) } : nil,
                               onRetry: { play(level) },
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
    }

    private func play(_ l: Int) {
        level = l
        model.restart(level: l)
    }

    private var hud: some View {
        HStack(spacing: 8) {
            chip("soccerball", "×\(engine.nextBallCount)")
            chip("square.stack.3d.up.fill", L("wb.hud.wave", engine.wavesSpawned, engine.totalWaves))
            chip("square.grid.3x3.fill", "\(engine.bricksLeft)")
        }
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(Theme.font(13, .bold)).foregroundStyle(Theme.ink)
            .lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Capsule().fill(Theme.raised))
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
    }

    @ViewBuilder
    private var footer: some View {
        if model.phase == .flying {
            Button { model.fast.toggle() } label: {
                Label(L("wb.fast"), systemImage: model.fast ? "forward.fill" : "forward")
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(model.fast ? Theme.onPrimary : Theme.ink)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Capsule().fill(model.fast ? Theme.primary : Theme.raised))
            }
            .buttonStyle(.plain)
            .frame(height: 40)
        } else {
            Text(L("wb.hint")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .frame(height: 40)
        }
    }
}

// MARK: - Terenul

private struct WallField: View {
    @ObservedObject var model: WallGameModel

    var body: some View {
        GeometryReader { geo in
            let u = geo.size.width / WallEngine.width
            Canvas { ctx, size in
                draw(&ctx, size: size, u: u)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard model.phase == .aiming else { return }
                        model.aim = model.engine.angle(toward: Double(v.location.x / u), Double(v.location.y / u))
                    }
                    .onEnded { _ in model.shoot() }
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .accessibilityLabel(L("wb.title"))
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, u: CGFloat) {
        let e = model.engine
        _ = model.frame

        // gazonul, în dungi
        let stripes = WallEngine.rows + 1
        for i in 0..<stripes {
            let rect = CGRect(x: 0, y: CGFloat(i) * size.height / CGFloat(stripes),
                              width: size.width, height: size.height / CGFloat(stripes) + 1)
            ctx.fill(Path(rect), with: .color(i % 2 == 0 ? Color(hex: 0x0E3B2A) : Color(hex: 0x0B3325)))
        }
        // cercul de la centru
        let centre = CGPoint(x: size.width / 2, y: size.height * 0.45)
        ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - 1.3 * u, y: centre.y - 1.3 * u, width: 2.6 * u, height: 2.6 * u)),
                   with: .color(.white.opacity(0.06)), lineWidth: 2)

        // linia pe care zidul nu are voie să o atingă
        var danger = Path()
        let dy = CGFloat(WallEngine.rows - 1) * u
        danger.move(to: CGPoint(x: 0, y: dy))
        danger.addLine(to: CGPoint(x: size.width, y: dy))
        ctx.stroke(danger, with: .color(Theme.red.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))

        // zidul
        let peak = max(1, e.blocks.map(\.maxHp).max() ?? 1)
        for b in e.blocks {
            let inset = 0.05 * u
            let rect = CGRect(x: CGFloat(b.col) * u + inset, y: CGFloat(b.row) * u + inset,
                              width: u - 2 * inset, height: u - 2 * inset)
            switch b.kind {
            case .extraBall:
                let c = CGPoint(x: rect.midX, y: rect.midY)
                let rr = 0.27 * u
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                           with: .color(Theme.gold), lineWidth: 2.5)
                ctx.draw(Text(verbatim: "+1").font(.system(size: 0.26 * u, weight: .heavy)).foregroundColor(Theme.gold), at: c)
            case .brick, .keeper:
                let flash = e.time - b.hitAt < 0.07
                let path = Path(roundedRect: rect, cornerRadius: 0.16 * u, style: .continuous)
                let color: Color = b.kind == .keeper ? Theme.gold : WallPalette.brick(Double(b.hp) / Double(peak))
                ctx.fill(path, with: .color(flash ? .white : color))
                ctx.stroke(path, with: .color(.white.opacity(0.22)), lineWidth: 1)
                ctx.draw(Text(verbatim: "\(b.hp)")
                    .font(.system(size: (b.hp > 99 ? 0.30 : 0.38) * u, weight: .heavy, design: .rounded))
                    .foregroundColor(b.kind == .keeper || flash ? Color.black : Color.white),
                         at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }

        // cărămizi sparte: un inel care se stinge
        for s in e.bursts {
            let t = CGFloat(min(1, max(0, (e.time - s.at) / 0.5)))
            let rr = (0.25 + 0.55 * t) * u
            ctx.stroke(Path(ellipseIn: CGRect(x: CGFloat(s.x) * u - rr, y: CGFloat(s.y) * u - rr, width: rr * 2, height: rr * 2)),
                       with: .color((s.gold ? Theme.gold : Color.white).opacity(Double(1 - t) * 0.8)), lineWidth: 3 * (1 - t) + 1)
        }

        let r = CGFloat(WallEngine.radius) * u
        let home = CGPoint(x: CGFloat(e.launcherX) * u, y: CGFloat(WallEngine.launchY) * u - r)

        // linia de țintire, cu o ricoșare din perete
        if e.phase == .aiming, let a = model.aim {
            var x = e.launcherX, y = WallEngine.launchY - WallEngine.radius
            var vx = cos(a), vy = -sin(a)
            let stepLen = 0.32
            for i in 0..<22 {
                x += vx * stepLen
                y += vy * stepLen
                if x < WallEngine.radius { x = WallEngine.radius; vx = abs(vx) }
                if x > WallEngine.width - WallEngine.radius { x = WallEngine.width - WallEngine.radius; vx = -abs(vx) }
                if y < WallEngine.radius { y = WallEngine.radius; vy = abs(vy) }
                let dot = (0.07 - 0.002 * CGFloat(i)) * u
                ctx.fill(Path(ellipseIn: CGRect(x: CGFloat(x) * u - dot, y: CGFloat(y) * u - dot, width: dot * 2, height: dot * 2)),
                         with: .color(.white.opacity(0.85 - 0.03 * Double(i))))
            }
        }

        // mingile în zbor
        for b in e.balls where b.active {
            ball(&ctx, at: CGPoint(x: CGFloat(b.x) * u, y: CGFloat(b.y) * u), r: r)
        }
        // mingea de pe linia de lansare
        if e.phase == .aiming || e.toLaunch > 0 {
            ball(&ctx, at: home, r: r)
            let n = e.phase == .aiming ? e.ballCount : e.toLaunch
            ctx.draw(Text(verbatim: "×\(n)").font(.system(size: 0.26 * u, weight: .heavy)).foregroundColor(.white.opacity(0.9)),
                     at: CGPoint(x: min(size.width - 0.45 * u, max(0.45 * u, home.x)), y: home.y + r + 0.22 * u))
        }
    }

    private func ball(_ ctx: inout GraphicsContext, at p: CGPoint, r: CGFloat) {
        let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .color(.white))
        ctx.stroke(Path(ellipseIn: rect), with: .color(.black.opacity(0.35)), lineWidth: 1)
        let k = r * 0.42
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - k, y: p.y - k, width: k * 2, height: k * 2)), with: .color(Color(hex: 0x1B1B22)))
    }
}

// MARK: - Rezultatul

private struct WallResultCard: View {
    let engine: WallEngine
    let onNext: (() -> Void)?
    let onRetry: () -> Void
    let onMenu: () -> Void

    private var won: Bool { engine.phase == .won }

    var body: some View {
        VStack(spacing: 14) {
            if won {
                WallStars(count: engine.stars, size: 30)
                Text(L("wb.won.title")).font(Theme.display(40)).foregroundStyle(Theme.ink)
                fact
            } else {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 34, weight: .bold)).foregroundStyle(Theme.red)
                Text(L("wb.lost.title")).font(Theme.display(40)).foregroundStyle(Theme.ink)
                Text(L("wb.lost.text")).font(Theme.font(15, .medium)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: 10) {
                if let onNext {
                    Button(L("wb.next"), action: onNext).buttonStyle(PrimaryButtonStyle())
                    Button(L("wb.again"), action: onRetry).buttonStyle(SecondaryButtonStyle())
                } else {
                    Button(L("wb.again"), action: onRetry).buttonStyle(PrimaryButtonStyle())
                }
                Button(L("wb.menu"), action: onMenu)
                    .font(Theme.font(15, .bold)).foregroundStyle(Theme.muted)
                    .padding(.top, 2)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: 420)
        .panel(padding: 22)
    }

    /// Cartonașul de istorie: finala ediției pe care tocmai ai câștigat-o.
    private var fact: some View {
        let e = engine.edition
        return VStack(spacing: 6) {
            GoldTag(text: L("wb.fact.final", String(e.year)))
            Text(verbatim: "\(WallText.flag(e.champion)) \(WallText.finalLine(e)) \(WallText.flag(e.runnerUp))")
                .font(Theme.font(19, .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.7)
            if let note = WallText.finalNote(e) {
                Text(note).font(Theme.font(14, .medium)).foregroundStyle(Theme.muted)
            }
            Text(L("wb.fact.host", WallText.hosts(e))).font(Theme.font(14, .medium)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.raised))
    }
}
