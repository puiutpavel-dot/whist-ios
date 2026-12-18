import SwiftUI

// MARK: - Culori

extension Theme {
    static let paper = Color(hex: 0x2F9E6B)
    static let paperGradient = [Color(hex: 0x2A8F62), Color(hex: 0x14503A), Color(hex: 0x071C15)]
    /// Foaia de caiet, liniatura, marginea terenului și cele două cerneluri.
    static let paperSheet = Color(hex: 0xF5F1E4)
    static let paperGrid = Color(hex: 0x8FB2DA)
    static let paperBorder = Color(hex: 0x23283A)
    static let paperBlue = Color(hex: 0x1D5FD0)
    static let paperRed = Color(hex: 0xD63A3A)
    static func paperInk(_ player: Int) -> Color { player == 0 ? paperBlue : paperRed }
}

// MARK: - Meniul

struct PaperMenuView: View {
    @AppStorage("ps.vsBot") private var vsBot = true
    @AppStorage("ps.level") private var level = 1
    @AppStorage("ps.games") private var gamesPlayed = 0
    @AppStorage("ps.wins") private var gamesWon = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("ps.title"), tagline: L("ps.menu.tagline"), gradient: Theme.paperGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { PaperArt(size: 132) }) {
            MenuLabel(L("xo.menu.mode"))
            Pills(options: [true, false], selection: $vsBot) { $0 ? L("xo.mode.bot") : L("xo.mode.two") }
            if vsBot {
                Divider().overlay(Theme.line)
                MenuLabel(L("xo.menu.level"))
                Pills(options: [0, 1, 2], selection: $level) { L("xo.level.\($0)") }
            }
            Text(vsBot ? L("ps.menu.botText") : L("ps.menu.twoText"))
                .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(isPresented: $playing) {
            PaperGameView(settings: PaperSettings(vsBot: vsBot, level: level)) { winner in
                // statisticile țin doar partidele cu calculatorul
                gamesPlayed += 1
                if winner == 0 { gamesWon += 1 }
            }
        }
        .sheet(isPresented: $showRules) { PaperRulesView() }
    }
}

struct PaperRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("ps.r.title"), color: Theme.paper, rules: [
            ("soccerball", L("ps.r.goal.t"), L("ps.r.goal.x")),
            ("arrow.up.right", L("ps.r.move.t"), L("ps.r.move.x")),
            ("arrow.triangle.turn.up.right.diamond.fill", L("ps.r.bounce.t"), L("ps.r.bounce.x")),
            ("xmark.octagon.fill", L("ps.r.stuck.t"), L("ps.r.stuck.x")),
            ("person.2.fill", L("ps.r.modes.t"), L("ps.r.modes.x")),
        ])
    }
}

/// Desenul din meniu: un colț de foaie de matematică, cu câteva linii și mingea.
struct PaperArt: View {
    var size: CGFloat = 120

    var body: some View {
        Canvas { ctx, canvas in
            let n = 5
            let cell = canvas.width / CGFloat(n)
            let sheet = Path(roundedRect: CGRect(origin: .zero, size: canvas), cornerRadius: canvas.width * 0.1)
            ctx.fill(sheet, with: .color(Theme.paperSheet))
            ctx.clip(to: sheet)
            var grid = Path()
            for i in 1..<n {
                grid.move(to: CGPoint(x: CGFloat(i) * cell, y: 0)); grid.addLine(to: CGPoint(x: CGFloat(i) * cell, y: canvas.height))
                grid.move(to: CGPoint(x: 0, y: CGFloat(i) * cell)); grid.addLine(to: CGPoint(x: canvas.width, y: CGFloat(i) * cell))
            }
            ctx.stroke(grid, with: .color(Theme.paperGrid.opacity(0.7)), lineWidth: 1)
            func p(_ x: Int, _ y: Int) -> CGPoint { CGPoint(x: CGFloat(x) * cell, y: CGFloat(y) * cell) }
            let blue: [(Int, Int)] = [(1, 4), (2, 3), (2, 2)]
            let red: [(Int, Int)] = [(2, 2), (3, 3), (4, 2)]
            let blue2: [(Int, Int)] = [(4, 2), (3, 1)]
            for (points, color) in [(blue, Theme.paperBlue), (red, Theme.paperRed), (blue2, Theme.paperBlue)] {
                var path = Path()
                path.move(to: p(points[0].0, points[0].1))
                for q in points.dropFirst() { path.addLine(to: p(q.0, q.1)) }
                ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: cell * 0.13, lineCap: .round, lineJoin: .round))
            }
            let ball = p(3, 1), r = cell * 0.24
            ctx.fill(Path(ellipseIn: CGRect(x: ball.x - r, y: ball.y - r, width: 2 * r, height: 2 * r)), with: .color(Theme.paperBorder))
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-6))
        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
    }
}

// MARK: - Terenul desenat

struct PaperBoard: View {
    let state: PaperState
    let lines: [PaperLine]
    let targets: [(node: Int, dir: Int)]
    let onPlay: (Int) -> Void

    /// Așezarea terenului într-un dreptunghi dat: latura unui pătrățel și colțul din stânga-sus (punctul 0, 0).
    struct Layout {
        let cell: CGFloat
        let origin: CGPoint
        let sheet: CGRect

        init(_ size: CGSize) {
            let across = CGFloat(PaperField.w) + 1.2, down = CGFloat(PaperField.h) + 3.0
            cell = min(size.width / across, size.height / down)
            let width = cell * across, height = cell * down
            sheet = CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
            origin = CGPoint(x: sheet.minX + cell * 0.6, y: sheet.minY + cell * 1.5)
        }

        func point(_ x: Int, _ y: Int) -> CGPoint {
            CGPoint(x: origin.x + CGFloat(x) * cell, y: origin.y + CGFloat(y) * cell)
        }
        func point(_ node: Int) -> CGPoint { point(PaperField.x(node), PaperField.y(node)) }
    }

    var body: some View {
        GeometryReader { geo in
            let layout = Layout(geo.size)
            Canvas { ctx, _ in draw(&ctx, layout) }
                .contentShape(Rectangle())
                .onTapGesture { location in
                    // se alege punctul permis cel mai apropiat de atingere
                    let near = targets.map { ($0.dir, hypot(layout.point($0.node).x - location.x, layout.point($0.node).y - location.y)) }
                        .min { $0.1 < $1.1 }
                    if let near, near.1 < layout.cell * 0.8 { onPlay(near.0) }
                }
        }
    }

    private func draw(_ ctx: inout GraphicsContext, _ l: Layout) {
        let w = PaperField.w, h = PaperField.h, g0 = PaperField.goalMin, g1 = PaperField.goalMax
        let cell = l.cell

        // foaia și liniatura de caiet
        let sheet = Path(roundedRect: l.sheet, cornerRadius: cell * 0.45)
        ctx.fill(sheet, with: .color(Theme.paperSheet))
        var grid = Path()
        var gx = l.origin.x - cell
        while gx < l.sheet.maxX {
            if gx > l.sheet.minX { grid.move(to: CGPoint(x: gx, y: l.sheet.minY)); grid.addLine(to: CGPoint(x: gx, y: l.sheet.maxY)) }
            gx += cell
        }
        var gy = l.origin.y - cell * 2
        while gy < l.sheet.maxY {
            if gy > l.sheet.minY { grid.move(to: CGPoint(x: l.sheet.minX, y: gy)); grid.addLine(to: CGPoint(x: l.sheet.maxX, y: gy)) }
            gy += cell
        }
        ctx.stroke(grid, with: .color(Theme.paperGrid.opacity(0.55)), lineWidth: 1)

        // porțile: cea de sus e apărată de roșu, cea de jos de albastru
        let top = CGRect(x: l.point(g0, -1).x, y: l.point(g0, -1).y, width: cell * CGFloat(g1 - g0), height: cell)
        let bottom = CGRect(x: l.point(g0, h).x, y: l.point(g0, h).y, width: cell * CGFloat(g1 - g0), height: cell)
        ctx.fill(Path(top), with: .color(Theme.paperRed.opacity(0.16)))
        ctx.fill(Path(bottom), with: .color(Theme.paperBlue.opacity(0.16)))

        // marginea terenului, cu cele două porți
        var border = Path()
        let outline = [(g0, 0), (0, 0), (0, h), (g0, h), (g0, h + 1), (g1, h + 1), (g1, h), (w, h), (w, 0), (g1, 0), (g1, -1), (g0, -1)]
        border.move(to: l.point(outline[0].0, outline[0].1))
        for q in outline.dropFirst() { border.addLine(to: l.point(q.0, q.1)) }
        border.closeSubpath()
        ctx.stroke(border, with: .color(Theme.paperBorder), style: StrokeStyle(lineWidth: max(2, cell * 0.075), lineJoin: .round))

        // linia de mijloc și punctul de start
        var middle = Path()
        middle.move(to: l.point(0, h / 2)); middle.addLine(to: l.point(w, h / 2))
        ctx.stroke(middle, with: .color(Theme.paperBorder.opacity(0.22)), style: StrokeStyle(lineWidth: 1.5, dash: [cell * 0.18, cell * 0.14]))
        let c = l.point(PaperField.center), cr = cell * 0.09
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - cr, y: c.y - cr, width: 2 * cr, height: 2 * cr)), with: .color(Theme.paperBorder.opacity(0.5)))

        // liniile trase, fiecare cu cerneala jucătorului
        for player in 0...1 {
            var path = Path()
            for line in lines where line.player == player {
                path.move(to: l.point(line.from)); path.addLine(to: l.point(line.to))
            }
            ctx.stroke(path, with: .color(Theme.paperInk(player)), style: StrokeStyle(lineWidth: max(2.5, cell * 0.1), lineCap: .round))
        }

        // punctele în care se poate muta
        let ink = Theme.paperInk(state.turn)
        for t in targets {
            let p = l.point(t.node), r = cell * 0.17
            let dot = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
            ctx.fill(dot, with: .color(Theme.paperSheet))
            ctx.stroke(dot, with: .color(ink), lineWidth: max(1.5, cell * 0.05))
        }

        // mingea
        let b = l.point(state.ball), r = cell * 0.24
        let ball = Path(ellipseIn: CGRect(x: b.x - r, y: b.y - r, width: 2 * r, height: 2 * r))
        ctx.fill(ball, with: .color(Theme.paperBorder))
        ctx.stroke(ball, with: .color(state.winner == nil ? ink : Theme.gold), lineWidth: max(2, cell * 0.07))
    }
}

// MARK: - Ecranul de joc

struct PaperGameView: View {
    @StateObject private var engine: PaperEngine
    @Environment(\.dismiss) private var dismiss
    let onRound: (Int) -> Void
    @State private var showRules = false
    private let frozen: Bool

    init(settings: PaperSettings, onRound: @escaping (Int) -> Void) {
        _engine = StateObject(wrappedValue: PaperEngine(settings: settings))
        self.onRound = onRound
        frozen = false
    }

    /// Pentru capturi: o poziție pregătită, fără mutări automate.
    init(engine: PaperEngine) {
        _engine = StateObject(wrappedValue: engine)
        onRound = { _ in }
        frozen = true
    }

    private var vsBot: Bool { engine.settings.vsBot }

    private var subtitle: String {
        vsBot ? L("xo.mode.bot") + " · " + L("xo.level.\(engine.settings.level)") : L("xo.mode.two")
    }

    private func name(_ player: Int) -> String {
        if vsBot { return player == engine.human ? L("name.you") : L("xo.bot") }
        return player == 0 ? L("ps.blue") : L("ps.red")
    }

    private var status: String {
        if let w = engine.state.winner {
            let how = engine.state.byGoal ? L("ps.end.goal") : L("ps.end.stuck")
            let who: String
            if vsBot { who = w == engine.human ? L("ps.win.you") : L("ps.win.bot") } else { who = L("ps.win.p", name(w)) }
            return how + " " + who
        }
        if vsBot {
            if engine.botTurn { return L("xo.turn.bot") }
            return engine.bounced ? L("ps.turn.again") : L("xo.turn.you")
        }
        return engine.bounced ? L("ps.turn.again.p", name(engine.state.turn)) : L("ps.turn.p", name(engine.state.turn))
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 10) {
                SimpleTopBar(title: L("xo.round", engine.round), subtitle: subtitle,
                             onClose: { dismiss() }, onRules: { showRules = true })
                score
                PaperBoard(state: engine.state, lines: engine.lines, targets: engine.targets) { dir in
                    guard !frozen else { return }
                    engine.play(dir: dir)
                    Haptics.tap()
                }
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(status).font(Theme.font(17, .bold))
                    .foregroundStyle(engine.isOver ? Theme.gold : Theme.ink)
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 22)
                SimplePill(title: L("xo.again"), icon: "arrow.clockwise", enabled: engine.isOver) { engine.nextRound() }
                    .padding(.bottom, 10)
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showRules) { PaperRulesView() }
        .task(id: engine.moves) {
            guard !frozen, engine.botTurn else { return }
            try? await Task.sleep(nanoseconds: 420_000_000)
            if Task.isCancelled { return }
            engine.playBotStep()
        }
        .onChange(of: engine.state.winner) { _, w in
            guard let w, !frozen else { return }
            if w == engine.human || !vsBot { Haptics.success() } else { Haptics.warning() }
            if vsBot { onRound(w) }
        }
    }

    private var score: some View {
        HStack(spacing: 8) {
            scoreChip(name(0), engine.wins[0], Theme.paperBlue, arrow: "arrow.up", active: !engine.isOver && engine.state.turn == 0)
            scoreChip(name(1), engine.wins[1], Theme.paperRed, arrow: "arrow.down", active: !engine.isOver && engine.state.turn == 1)
        }
    }

    /// Scorul unui jucător; săgeata arată spre poarta în care trebuie să marcheze.
    private func scoreChip(_ name: String, _ value: Int, _ color: Color, arrow: String, active: Bool) -> some View {
        HStack(spacing: 10) {
            Text(verbatim: "\(value)").font(Theme.display(28)).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 2) {
                Text(name.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 4) {
                    Circle().fill(color).frame(width: 9, height: 9)
                    Image(systemName: arrow).font(.system(size: 11, weight: .black)).foregroundStyle(color)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(active ? color : Theme.line, lineWidth: active ? 2 : 1))
        .accessibilityElement(children: .combine)
    }
}
