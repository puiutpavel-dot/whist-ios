import SwiftUI
import QuartzCore

// MARK: - Culori, nume, steaguri

extension Theme {
    static let wall = Color(hex: 0x2FB36B)
    /// Culorile cartonașului din meniul principal: verde de gazon, spre albastru de noapte.
    static let wallGradient = [Color(hex: 0x1E8F5A), Color(hex: 0x0E4A4A), Color(hex: 0x06131F)]
}

enum WallText {
    /// Echipele fără cod de țară actual au nume propriu în texte (wb.team.<cod>).
    private static let special: Set<String> = ["ENG", "SCO", "WAL", "NIR", "FRG", "GDR", "TCH", "URS", "YUG", "ZAI", "DEI", "SCG"]

    /// Numele echipei în limba telefonului. Țările actuale vin din sistem; echipele istorice au text propriu.
    static func team(_ code: String) -> String {
        if special.contains(code) { return L("wb.team.\(code.lowercased())") }
        return Locale.current.localizedString(forRegionCode: code) ?? code
    }

    /// Steagul ca emoji, sau nil pentru echipele care nu au unul (se desenează o emblemă cu inițiale).
    static func flag(_ code: String) -> String? {
        switch code {
        case "ENG": return "🏴󠁧󠁢󠁥󠁮󠁧󠁿"
        case "SCO": return "🏴󠁧󠁢󠁳󠁣󠁴󠁿"
        case "WAL": return "🏴󠁧󠁢󠁷󠁬󠁳󠁿"
        case "FRG": return "🇩🇪"
        default:
            guard code.count == 2 else { return nil }
            var s = ""
            for u in code.uppercased().unicodeScalars {
                guard let r = UnicodeScalar(127_397 + u.value) else { return nil }
                s.unicodeScalars.append(r)
            }
            return s
        }
    }

    static func hosts(_ e: WallEdition) -> String {
        e.hosts.map(team).joined(separator: " · ")
    }

    static func hostFlags(_ e: WallEdition) -> String {
        e.hosts.compactMap(flag).joined(separator: " ")
    }

    /// „Grupa A”, „Sferturi”, „Finala” …
    static func stage(_ m: WallMatch) -> String {
        let name: String
        switch m.stage {
        case .group: name = m.group.isEmpty ? L("wb.stage.groups") : L("wb.stage.g", m.group)
        case .secondGroup: name = m.group.isEmpty ? L("wb.stage.g2s") : L("wb.stage.g2", m.group)
        case .finalRound: name = L("wb.stage.fr")
        case .r32: name = L("wb.stage.r32")
        case .r16: name = L("wb.stage.r16")
        case .quarter: name = L("wb.stage.qf")
        case .semi: name = L("wb.stage.sf")
        case .third: name = L("wb.stage.p3")
        case .final: name = L("wb.stage.f")
        }
        return m.replay ? L("wb.stage.replay", name) : name
    }

    /// Titlul secțiunii din lista de meciuri (faza, fără litera grupei).
    static func section(_ m: WallMatch) -> String {
        switch m.stage {
        case .group: return L("wb.stage.groups")
        case .secondGroup: return L("wb.stage.g2s")
        default: return stage(m)
        }
    }

    /// „după prelungiri” / „4–2 la loviturile de departajare”, dacă e cazul.
    static func note(_ m: WallMatch) -> String? {
        switch m.extra {
        case 1: return L("wb.fact.aet")
        case 2: return L("wb.fact.pens", "\(m.homePens)–\(m.awayPens)")
        default: return nil
        }
    }
}

/// Steagul unei echipe, rotund. Echipele fără steag emoji primesc o emblemă cu codul lor.
struct WallFlag: View {
    let code: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hex: 0x2A2A36), Color(hex: 0x15151C)], startPoint: .top, endPoint: .bottom))
            if let flag = WallText.flag(code) {
                Text(verbatim: flag).font(.system(size: size * 1.5)).fixedSize()
            } else {
                Text(verbatim: code).font(.system(size: size * 0.3, weight: .heavy, design: .rounded)).foregroundStyle(Theme.gold)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: max(1, size * 0.04)))
        .shadow(color: .black.opacity(0.35), radius: size * 0.08, y: size * 0.04)
        .accessibilityHidden(true)
    }
}

/// Tabela de marcaj: echipele cu steaguri, scorul și minutul la care a ajuns meciul.
struct WallScoreboard: View {
    let match: WallMatch
    let home: Int
    let away: Int
    /// nil = meci terminat (se arată nota de final în locul minutului).
    let minute: Int?
    var compact = false

    private var flagSize: CGFloat { compact ? 38 : 46 }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            side(match.home)
            VStack(spacing: 4) {
                HStack(spacing: 10) {
                    Text(verbatim: "\(home)").contentTransition(.numericText())
                    Text(verbatim: "–").foregroundStyle(Theme.muted)
                    Text(verbatim: "\(away)").contentTransition(.numericText())
                }
                .font(Theme.display(compact ? 36 : 42)).foregroundStyle(Theme.ink)
                .monospacedDigit()
                if let minute {
                    Text(verbatim: "\(minute)'").font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                        .contentTransition(.numericText())
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.line)
                            Capsule().fill(Theme.gold)
                                .frame(width: geo.size.width * CGFloat(minute) / CGFloat(max(1, match.duration)))
                        }
                    }
                    .frame(width: 84, height: 4)
                } else {
                    Text(WallText.note(match) ?? L("wb.fulltime"))
                        .font(Theme.font(12, .bold)).foregroundStyle(Theme.gold)
                        .multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.7)
                }
            }
            .frame(minWidth: 96)
            .animation(.spring(response: 0.35), value: home + away)
            side(match.away)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(WallText.team(match.home)) \(home) – \(away) \(WallText.team(match.away))"))
    }

    private func side(_ code: String) -> some View {
        VStack(spacing: 6) {
            WallFlag(code: code, size: flagSize)
            Text(WallText.team(code)).font(Theme.font(compact ? 12 : 13, .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(height: compact ? 30 : 32, alignment: .top)
        }
        .frame(maxWidth: .infinity)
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

    init(match: WallMatch, seed: UInt64? = nil, frozen: Bool = false) {
        engine = WallEngine(match: match, seed: seed)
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
    }

    @objc private func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        let dt = last == 0 ? 1.0 / 60 : min(0.05, now - last)
        last = now
        engine.advance(dt * (fast ? 3 : 1))
        if engine.phase != phase {
            phase = engine.phase
            if phase != .flying { fast = false }
            if phase == .won { WallProgress.record(engine.match, stars: engine.stars) }
        }
        frame &+= 1
    }
}

// MARK: - Meniul jocului

struct WallMenuView: View {
    @State private var stars = WallProgress.stars
    @State private var playing: WallMatch?
    @State private var showRules = false
    @AppStorage("wall.lastEdition") private var lastEdition = 0

    private var edition: Int { min(max(0, lastEdition), WallEdition.all.count - 1) }
    private var upNext: WallMatch? { WallProgress.nextMatch(in: edition, stars: stars) }
    private var won: Int { stars.values.filter { $0 > 0 }.count }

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

                    if let m = upNext {
                        VStack(spacing: 12) {
                            HStack(spacing: 10) {
                                WallFlag(code: m.home, size: 30)
                                VStack(spacing: 2) {
                                    Text(verbatim: "\(WallText.team(m.home)) – \(WallText.team(m.away))")
                                        .font(Theme.font(15, .bold)).foregroundStyle(Theme.ink)
                                        .lineLimit(1).minimumScaleFactor(0.6)
                                    Text(verbatim: "\(m.year) · \(WallText.stage(m))")
                                        .font(Theme.font(12, .medium)).foregroundStyle(Theme.muted)
                                        .lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity)
                                WallFlag(code: m.away, size: 30)
                            }
                            Button(L("wb.menu.play")) { playing = m }.buttonStyle(PrimaryButtonStyle())
                            Button(L("w.menu.rules")) { showRules = true }.buttonStyle(SecondaryButtonStyle())
                        }
                        .panel(padding: 16)
                    }

                    HStack(spacing: 12) {
                        stat("\(won)/\(WallMatches.all.count)", L("wb.stat.levels"))
                        stat("\(stars.values.reduce(0, +))", L("wb.stat.stars"))
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text(L("wb.menu.editions")).font(Theme.display(22)).foregroundStyle(Theme.ink)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                            ForEach(0..<WallEdition.all.count, id: \.self) { i in
                                NavigationLink {
                                    WallEditionView(edition: i)
                                } label: {
                                    let list = WallMatches.byEdition[i]
                                    WallEditionCell(edition: WallEdition.all[i],
                                                    done: list.filter { (stars[$0.key] ?? 0) > 0 }.count,
                                                    total: list.count)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .panel(padding: 16)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
        .onAppear { stars = WallProgress.stars }
        .fullScreenCover(item: $playing, onDismiss: { stars = WallProgress.stars }) { m in
            WallGameView(match: m)
        }
        .sheet(isPresented: $showRules) { WallRulesView() }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.display(30)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .panel(padding: 14)
    }
}

private struct WallEditionCell: View {
    let edition: WallEdition
    let done: Int
    let total: Int

    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: String(edition.year)).font(Theme.display(26)).foregroundStyle(Theme.ink)
            Text(verbatim: WallText.hostFlags(edition)).font(.system(size: 16))
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(verbatim: "\(done)/\(total)").font(Theme.font(12, .bold))
                .foregroundStyle(done == total ? Theme.gold : Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.raised))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(done > 0 ? Theme.gold.opacity(0.6) : Theme.line, lineWidth: 1))
        .accessibilityLabel(Text(verbatim: "\(edition.year), \(WallText.hosts(edition)), \(done)/\(total)"))
    }
}

// MARK: - Meciurile unei ediții

struct WallEditionView: View {
    let edition: Int
    @State private var stars = WallProgress.stars
    @State private var playing: WallMatch?
    @AppStorage("wall.lastEdition") private var lastEdition = 0

    private var info: WallEdition { WallEdition.all[edition] }
    private var matches: [WallMatch] { WallMatches.byEdition[edition] }

    /// Meciurile, împărțite pe faze, în ordinea în care s-au jucat.
    private var sections: [WallSection] {
        var out: [WallSection] = []
        for m in matches {
            let title = WallText.section(m)
            if let last = out.last, last.title == title {
                out[out.count - 1].matches.append(m)
            } else {
                out.append(WallSection(id: out.count, title: title, matches: [m]))
            }
        }
        return out
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                LazyVStack(spacing: 10) {
                    VStack(spacing: 6) {
                        Text(verbatim: String(info.year)).font(Theme.display(54)).foregroundStyle(Theme.ink)
                        Text(verbatim: "\(WallText.hostFlags(info))  \(WallText.hosts(info))")
                            .font(Theme.font(15, .semibold)).foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        Text(L("wb.ed.progress", matches.filter { (stars[$0.key] ?? 0) > 0 }.count, matches.count))
                            .font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                    }
                    .padding(.bottom, 8)

                    ForEach(sections) { section in
                        Text(section.title.uppercased())
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 10)
                        ForEach(section.matches) { m in
                            let open = WallProgress.isUnlocked(m, in: stars)
                            Button {
                                lastEdition = edition
                                playing = m
                            } label: {
                                WallMatchRow(match: m, stars: stars[m.key] ?? 0, open: open)
                            }
                            .buttonStyle(.plain)
                            .disabled(!open)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("")
        .onAppear { stars = WallProgress.stars }
        .fullScreenCover(item: $playing, onDismiss: { stars = WallProgress.stars }) { m in
            WallGameView(match: m)
        }
    }
}

private struct WallSection: Identifiable {
    let id: Int
    let title: String
    var matches: [WallMatch]
}

/// Un meci în listă: steaguri, echipe și, după ce l-ai câștigat, scorul.
private struct WallMatchRow: View {
    let match: WallMatch
    let stars: Int
    let open: Bool

    var body: some View {
        HStack(spacing: 8) {
            WallFlag(code: match.home, size: 30)
            Text(WallText.team(match.home)).font(Theme.font(14, .bold)).foregroundStyle(Theme.ink)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 2) {
                if match.stage == .group || match.stage == .secondGroup, !match.group.isEmpty {
                    Text(verbatim: match.group).font(.system(size: 10, weight: .heavy)).foregroundStyle(Theme.muted)
                }
                if stars > 0 {
                    Text(verbatim: "\(match.homeGoals) – \(match.awayGoals)")
                        .font(Theme.display(22)).foregroundStyle(Theme.ink)
                    WallStars(count: stars, size: 9)
                } else if open {
                    Image(systemName: "play.circle.fill").font(.system(size: 24)).foregroundStyle(Theme.primary)
                } else {
                    Image(systemName: "lock.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.muted)
                        .frame(height: 24)
                }
            }
            .frame(width: 64)
            Text(WallText.team(match.away)).font(Theme.font(14, .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.trailing)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .trailing)
            WallFlag(code: match.away, size: 30)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(stars > 0 ? Theme.gold.opacity(0.55) : Theme.line, lineWidth: 1))
        .opacity(open ? 1 : 0.45)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(WallText.team(match.home)) – \(WallText.team(match.away))"))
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
            ("sportscourt.fill", L("wb.r.match.t"), L("wb.r.match.x")),
            ("trophy.fill", L("wb.r.end.t"), L("wb.r.end.x")),
            ("info.circle.fill", L("wb.r.data.t"), L("wb.r.data.x")),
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
    @State private var confirmQuit = false
    @State private var showRules = false

    init(match: WallMatch) {
        _model = StateObject(wrappedValue: WallGameModel(match: match))
    }

    /// Pentru capturi: meci cu sămânță fixă, oprit, cu linia de țintire desenată și o parte din zid deja spartă.
    init(match: WallMatch, seed: UInt64, aim: Double, progress: Double) {
        let m = WallGameModel(match: match, seed: seed, frozen: true)
        m.engine.showProgress(progress)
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
                SimpleTopBar(title: WallText.stage(match),
                             subtitle: "\(match.year) · \(WallText.hosts(engine.edition))",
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
                WallResultCard(engine: engine,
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
    }

    /// Trecerea la meciul următor din ediție, doar după o victorie.
    private var nextAction: (() -> Void)? {
        guard engine.phase == .won, let m = WallMatches.next(after: match) else { return nil }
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
                        Text(verbatim: "\(g.minute)'  \(WallText.team(g.home ? match.home : match.away))")
                    } icon: {
                        Image(systemName: "soccerball")
                    }
                } else {
                    Text(L("wb.kickoff"))
                }
            }
            .font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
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
    private var match: WallMatch { engine.match }

    var body: some View {
        let score = engine.score
        return VStack(spacing: 14) {
            if won {
                WallStars(count: engine.stars, size: 28)
                Text(L("wb.won.title")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 32, weight: .bold)).foregroundStyle(Theme.red)
                Text(L("wb.lost.title")).font(Theme.display(34)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 8) {
                GoldTag(text: "\(match.year) · \(WallText.stage(match))")
                WallScoreboard(match: match, home: score.home, away: score.away, minute: won ? nil : engine.minute)
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.raised))

            if !won {
                Text(L("wb.lost.text")).font(Theme.font(14, .medium)).foregroundStyle(Theme.muted)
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
        }
        .frame(maxWidth: 420)
        .panel(padding: 20)
    }
}
