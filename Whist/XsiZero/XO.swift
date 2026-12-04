import Foundation
import SwiftUI

/// X și 0 — trei în linie pe o tablă de 3 × 3. Cu calculatorul (trei niveluri) sau în doi, pe același telefon.
/// Se joacă rundă după rundă; cine începe se schimbă la fiecare rundă.

// MARK: - Reguli și robot (funcții simple, fără stare)

enum XOMark: Int, Equatable {
    case x = 1, o = 2
    var other: XOMark { self == .x ? .o : .x }
    var symbol: String { self == .x ? "X" : "0" }
}

enum XORules {
    static let lines: [[Int]] = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6],
    ]

    /// Linia câștigătoare și semnul ei, dacă există.
    static func winner(_ b: [XOMark?]) -> (mark: XOMark, line: [Int])? {
        for l in lines {
            if let m = b[l[0]], b[l[1]] == m, b[l[2]] == m { return (m, l) }
        }
        return nil
    }

    static func empty(_ b: [XOMark?]) -> [Int] { b.indices.filter { b[$0] == nil } }
    static func isOver(_ b: [XOMark?]) -> Bool { winner(b) != nil || empty(b).isEmpty }
}

enum XOBot {
    /// Mutarea robotului. Nivel 0: la întâmplare. Nivel 1: câștigă sau blochează dacă poate, altfel la întâmplare.
    /// Nivel 2: joacă perfect (nu pierde niciodată).
    static func move<G: RandomNumberGenerator>(_ board: [XOMark?], as mark: XOMark, level: Int, using rng: inout G) -> Int? {
        let free = XORules.empty(board)
        guard !free.isEmpty else { return nil }
        if level <= 0 { return free.randomElement(using: &rng) }
        if let win = finishing(board, mark) { return win }
        if let block = finishing(board, mark.other) { return block }
        if level == 1 { return free.randomElement(using: &rng) }

        var best = Int.min
        var choices: [Int] = []
        var b = board
        for i in free {
            b[i] = mark
            let score = -negamax(&b, mark.other, depth: 1)
            b[i] = nil
            if score > best { best = score; choices = [i] } else if score == best { choices.append(i) }
        }
        return choices.randomElement(using: &rng)
    }

    /// Căsuța care încheie o linie pentru `mark`, dacă există.
    private static func finishing(_ board: [XOMark?], _ mark: XOMark) -> Int? {
        for l in XORules.lines {
            let mine = l.filter { board[$0] == mark }.count
            let free = l.filter { board[$0] == nil }
            if mine == 2, free.count == 1 { return free[0] }
        }
        return nil
    }

    /// Valoarea poziției pentru cel care e la mutare: pozitiv = câștigă (mai repede e mai bine), 0 = remiză.
    private static func negamax(_ b: inout [XOMark?], _ turn: XOMark, depth: Int) -> Int {
        if let w = XORules.winner(b) { return w.mark == turn ? 10 - depth : depth - 10 }
        let free = XORules.empty(b)
        if free.isEmpty { return 0 }
        var best = Int.min
        for i in free {
            b[i] = turn
            best = max(best, -negamax(&b, turn.other, depth: depth + 1))
            b[i] = nil
        }
        return best
    }
}

// MARK: - Partida

struct XOSettings: Equatable {
    /// true = cu calculatorul (tu ești X), false = doi jucători pe același telefon.
    var vsBot = true
    /// 0 ușor, 1 mediu, 2 greu.
    var level = 1
}

@MainActor
final class XOEngine: ObservableObject {
    enum Result: Equatable { case win(XOMark), draw }

    @Published private(set) var board = [XOMark?](repeating: nil, count: 9)
    @Published private(set) var turn: XOMark = .x
    @Published private(set) var result: Result?
    @Published private(set) var winLine: [Int] = []
    @Published private(set) var round = 1
    @Published private(set) var winsX = 0
    @Published private(set) var winsO = 0
    @Published private(set) var draws = 0
    /// Crește la fiecare mutare; ecranul îl folosește ca să pornească mutarea robotului.
    @Published private(set) var moves = 0

    let settings: XOSettings
    let human: XOMark = .x
    private var starter: XOMark = .x

    init(settings: XOSettings = XOSettings()) {
        self.settings = settings
    }

    var isOver: Bool { result != nil }
    var botTurn: Bool { settings.vsBot && !isOver && turn != human }

    /// Mutarea jucătorului (în doi: a celui aflat la rând).
    func play(_ cell: Int) {
        guard !isOver, !botTurn, board.indices.contains(cell), board[cell] == nil else { return }
        place(cell)
    }

    /// Mutarea robotului, dacă e rândul lui.
    func playBot() {
        guard botTurn else { return }
        var rng = SystemRandomNumberGenerator()
        if let cell = XOBot.move(board, as: turn, level: settings.level, using: &rng) { place(cell) }
    }

    func nextRound() {
        guard isOver else { return }
        board = [XOMark?](repeating: nil, count: 9)
        result = nil
        winLine = []
        round += 1
        starter = starter.other
        turn = starter
        moves += 1
    }

    private func place(_ cell: Int) {
        board[cell] = turn
        moves += 1
        if let w = XORules.winner(board) {
            winLine = w.line
            result = .win(w.mark)
            if w.mark == .x { winsX += 1 } else { winsO += 1 }
        } else if XORules.empty(board).isEmpty {
            result = .draw
            draws += 1
        } else {
            turn = turn.other
        }
    }

    /// Pentru capturi: o poziție de mijloc de joc, cu tine la mutare.
    static func demo() -> XOEngine {
        let e = XOEngine(settings: XOSettings(vsBot: true, level: 2))
        e.board[4] = .x; e.board[0] = .o; e.board[8] = .x; e.board[2] = .o
        e.turn = .x
        e.winsX = 1; e.draws = 2; e.round = 4
        return e
    }
}

// MARK: - Meniul

extension Theme {
    static let xo = Color(hex: 0xF0732E)
    static let xoGradient = [Color(hex: 0xD9591C), Color(hex: 0x7A2A12), Color(hex: 0x1F0B07)]
    static let xoX = Color(hex: 0xFFB347)
    static let xoO = Color(hex: 0x5CC8FF)
}

struct XOMenuView: View {
    @AppStorage("xo.vsBot") private var vsBot = true
    @AppStorage("xo.level") private var level = 1
    @AppStorage("xo.games") private var gamesPlayed = 0
    @AppStorage("xo.wins") private var gamesWon = 0
    @AppStorage("xo.draws") private var gamesDrawn = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("xo.title"), tagline: L("xo.menu.tagline"), gradient: Theme.xoGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(gamesDrawn)", L("xo.stat.draws"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { XOArt(cell: 44) }) {
            MenuLabel(L("xo.menu.mode"))
            Pills(options: [true, false], selection: $vsBot) { $0 ? L("xo.mode.bot") : L("xo.mode.two") }
            if vsBot {
                Divider().overlay(Theme.line)
                MenuLabel(L("xo.menu.level"))
                Pills(options: [0, 1, 2], selection: $level) { L("xo.level.\($0)") }
            }
            Text(vsBot ? L("xo.menu.botText") : L("xo.menu.twoText"))
                .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(isPresented: $playing) {
            XOGameView(settings: XOSettings(vsBot: vsBot, level: level)) { result in
                // statisticile țin doar partidele cu calculatorul
                gamesPlayed += 1
                if result == .win(.x) { gamesWon += 1 }
                if result == .draw { gamesDrawn += 1 }
            }
        }
        .sheet(isPresented: $showRules) { XORulesView() }
    }
}

struct XORulesView: View {
    var body: some View {
        SimpleRulesView(title: L("xo.r.title"), color: Theme.xo, rules: [
            ("flag.checkered", L("xo.r.goal.t"), L("xo.r.goal.x")),
            ("hand.tap.fill", L("xo.r.turn.t"), L("xo.r.turn.x")),
            ("person.2.fill", L("xo.r.modes.t"), L("xo.r.modes.x")),
        ])
    }
}

/// Desenul din meniu: o tablă mică, cu o linie de X.
struct XOArt: View {
    var cell: CGFloat = 40
    private let demo: [XOMark?] = [.x, .o, nil, nil, .x, .o, nil, nil, .x]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { c in
                        RoundedRectangle(cornerRadius: cell * 0.2, style: .continuous)
                            .fill(.black.opacity(0.28))
                            .frame(width: cell, height: cell)
                            .overlay { XOMarkView(mark: demo[r * 3 + c], highlight: r == c).padding(cell * 0.22) }
                    }
                }
            }
        }
        .rotationEffect(.degrees(-6))
    }
}

/// X din două linii, 0 dintr-un cerc.
struct XOMarkView: View {
    let mark: XOMark?
    var highlight = false

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            let w = max(3, s * 0.17)
            ZStack {
                if mark == .x {
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: s, y: s))
                        p.move(to: CGPoint(x: s, y: 0)); p.addLine(to: CGPoint(x: 0, y: s))
                    }
                    .stroke(highlight ? Theme.gold : Theme.xoX, style: StrokeStyle(lineWidth: w, lineCap: .round))
                } else if mark == .o {
                    Circle()
                        .strokeBorder(highlight ? Theme.gold : Theme.xoO, lineWidth: w)
                }
            }
            .frame(width: s, height: s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Ecranul de joc

struct XOGameView: View {
    @StateObject private var engine: XOEngine
    @Environment(\.dismiss) private var dismiss
    let onRound: (XOEngine.Result) -> Void
    @State private var showRules = false
    private let frozen: Bool

    init(settings: XOSettings, onRound: @escaping (XOEngine.Result) -> Void) {
        _engine = StateObject(wrappedValue: XOEngine(settings: settings))
        self.onRound = onRound
        frozen = false
    }

    /// Pentru capturi: o poziție pregătită, fără mutări automate.
    init(engine: XOEngine) {
        _engine = StateObject(wrappedValue: engine)
        onRound = { _ in }
        frozen = true
    }

    private var subtitle: String {
        engine.settings.vsBot ? L("xo.mode.bot") + " · " + L("xo.level.\(engine.settings.level)") : L("xo.mode.two")
    }

    private var status: String {
        if let r = engine.result {
            switch r {
            case .draw: return L("xo.draw")
            case .win(let m):
                if !engine.settings.vsBot { return L("xo.win.mark", m.symbol) }
                return m == engine.human ? L("xo.win.you") : L("xo.win.bot")
            }
        }
        if !engine.settings.vsBot { return L("xo.turn.mark", engine.turn.symbol) }
        return engine.botTurn ? L("xo.turn.bot") : L("xo.turn.you")
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            VStack(spacing: 14) {
                SimpleTopBar(title: L("xo.round", engine.round), subtitle: subtitle,
                             onClose: { dismiss() }, onRules: { showRules = true })
                score
                Spacer(minLength: 0)
                board
                Spacer(minLength: 0)
                Text(status).font(Theme.font(18, .bold))
                    .foregroundStyle(engine.isOver ? Theme.gold : Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                SimplePill(title: L("xo.again"), icon: "arrow.clockwise", enabled: engine.isOver) { engine.nextRound() }
                    .padding(.bottom, 10)
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showRules) { XORulesView() }
        .task(id: engine.moves) {
            guard !frozen, engine.botTurn else { return }
            try? await Task.sleep(nanoseconds: 450_000_000)
            if Task.isCancelled { return }
            engine.playBot()
        }
        .onChange(of: engine.result) { _, r in
            guard let r, !frozen else { return }
            if case .win(let m) = r, m == engine.human || !engine.settings.vsBot { Haptics.success() } else { Haptics.warning() }
            if engine.settings.vsBot { onRound(r) }
        }
    }

    private var score: some View {
        HStack(spacing: 8) {
            scoreChip(engine.settings.vsBot ? L("name.you") : "X", "X", engine.winsX, Theme.xoX,
                      active: !engine.isOver && engine.turn == .x)
            scoreChip(L("xo.stat.draws"), "=", engine.draws, Theme.muted, active: false)
            scoreChip(engine.settings.vsBot ? L("xo.bot") : "0", "0", engine.winsO, Theme.xoO,
                      active: !engine.isOver && engine.turn == .o)
        }
    }

    private func scoreChip(_ name: String, _ sign: String, _ value: Int, _ color: Color, active: Bool) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: "\(value)").font(Theme.display(30)).foregroundStyle(Theme.ink)
            HStack(spacing: 4) {
                Text(verbatim: sign).font(.system(size: 12, weight: .black)).foregroundStyle(color)
                Text(name.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(active ? color : Theme.line, lineWidth: active ? 2 : 1))
    }

    private var board: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height, 420)
            let gap: CGFloat = 10
            let cell = (side - 2 * gap) / 3
            VStack(spacing: gap) {
                ForEach(0..<3, id: \.self) { r in
                    HStack(spacing: gap) {
                        ForEach(0..<3, id: \.self) { c in
                            let i = r * 3 + c
                            let win = engine.winLine.contains(i)
                            Button {
                                engine.play(i)
                                Haptics.tap()
                            } label: {
                                RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                                    .fill(win ? Theme.gold.opacity(0.16) : Theme.surface)
                                    .overlay(RoundedRectangle(cornerRadius: cell * 0.18, style: .continuous)
                                        .strokeBorder(win ? Theme.gold : Theme.line, lineWidth: win ? 2 : 1))
                                    .overlay {
                                        XOMarkView(mark: engine.board[i], highlight: win)
                                            .padding(cell * 0.24)
                                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                                    }
                                    .frame(width: cell, height: cell)
                            }
                            .buttonStyle(.plain)
                            .disabled(engine.board[i] != nil || engine.isOver || engine.botTurn)
                            .accessibilityLabel(Text(verbatim: engine.board[i]?.symbol ?? "\(i + 1)"))
                        }
                    }
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: engine.moves)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
