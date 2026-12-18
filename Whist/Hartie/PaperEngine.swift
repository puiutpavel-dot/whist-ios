import Foundation

/// Fotbal pe hârtie — jocul de pe caietul de matematică. Mingea pornește din centru și se mută, pe rând,
/// cu câte o linie până la un punct vecin (și pe diagonală). Nicio linie nu se trage de două ori, iar pe
/// marginea terenului nu se merge. Dacă mingea ajunge într-un punct deja atins (sau pe margine), ricoșează:
/// același jucător mai mută o dată. Câștigă cine duce mingea în poarta adversă; cine rămâne fără mutări pierde.

// MARK: - Terenul

enum PaperField {
    /// Terenul are 8 × 10 pătrățele; porțile sunt late de două pătrățele, câte una la fiecare capăt.
    static let w = 8, h = 10
    static let cols = w + 1
    /// Rândurile de puncte: y = -1 (poarta de sus) … h + 1 (poarta de jos).
    static let rows = h + 3
    static let count = cols * rows
    static let goalMin = w / 2 - 1, goalMax = w / 2 + 1

    /// Cele opt direcții; direcția opusă lui `d` este `7 - d`.
    static let dx = [-1, 0, 1, -1, 1, -1, 0, 1]
    static let dy = [-1, -1, -1, 0, 0, 1, 1, 1]

    static func node(_ x: Int, _ y: Int) -> Int { (y + 1) * cols + x }
    static func x(_ n: Int) -> Int { n % cols }
    static func y(_ n: Int) -> Int { n / cols - 1 }
    static let center = node(w / 2, h / 2)

    static func valid(_ x: Int, _ y: Int) -> Bool {
        guard (0...w).contains(x) else { return false }
        if (0...h).contains(y) { return true }
        return (y == -1 || y == h + 1) && (goalMin...goalMax).contains(x)
    }

    /// Cine marchează dacă mingea ajunge aici: 0 (atacă poarta de sus), 1 (atacă poarta de jos) sau nil.
    static func scorer(_ n: Int) -> Int? {
        let y = y(n)
        return y == -1 ? 0 : (y == h + 1 ? 1 : nil)
    }

    /// Punctele de pe marginea terenului (și stâlpii porților): din ele mingea ricoșează de la început.
    static let border: [Bool] = (0..<count).map { n in
        let x = x(n), y = y(n)
        guard (0...h).contains(y) else { return false }
        if x == 0 || x == w { return true }
        return (y == 0 || y == h) && (x <= goalMin || x >= goalMax)
    }

    /// Vecinul fiecărui punct în fiecare direcție, sau -1 dacă linia nu se poate trage (în afara terenului
    /// sau de-a lungul marginii).
    static let neighbor: [[Int]] = (0..<count).map { n in
        let x = x(n), y = y(n)
        return (0..<8).map { d in
            guard (0...h).contains(y), valid(x, y) else { return -1 }
            let nx = x + dx[d], ny = y + dy[d]
            guard valid(nx, ny) else { return -1 }
            if ny == -1 || ny == h + 1 {
                // în poartă se intră doar din gura porții, și nu de-a lungul stâlpului
                guard (goalMin...goalMax).contains(x) else { return -1 }
                if dx[d] == 0 && (x == goalMin || x == goalMax) { return -1 }
                return node(nx, ny)
            }
            if dy[d] == 0, y == 0 || y == h {
                // linia de fund: liberă doar în gura porții
                guard min(x, nx) >= goalMin, max(x, nx) <= goalMax else { return -1 }
            }
            if dx[d] == 0, x == 0 || x == w { return -1 }
            return node(nx, ny)
        }
    }

    /// Distanța (în mutări, fără obstacole) până la poarta în care marchează jucătorul `p`.
    static func distance(_ n: Int, toGoalOf p: Int) -> Int {
        let gy = p == 0 ? -1 : h + 1
        return max(abs(x(n) - w / 2) - 1, abs(y(n) - gy), 0)
    }
}

// MARK: - Poziția

struct PaperState: Equatable {
    /// Pentru fiecare punct, direcțiile în care s-a tras deja o linie (câte un bit).
    var used = [UInt8](repeating: 0, count: PaperField.count)
    var ball = PaperField.center
    /// Cine e la mutare: 0 atacă poarta de sus, 1 pe cea de jos.
    var turn = 0
    var winner: Int?
    /// Partida s-a încheiat cu gol (altfel: un jucător a rămas fără mutări).
    var byGoal = false

    func isVisited(_ n: Int) -> Bool { used[n] != 0 || PaperField.border[n] }

    func canPlay(_ d: Int) -> Bool {
        winner == nil && PaperField.neighbor[ball][d] >= 0 && used[ball] & (1 << UInt8(d)) == 0
    }

    var moves: [Int] { (0..<8).filter(canPlay) }

    /// Trage linia în direcția `d` (trebuie să fie permisă). Întoarce true dacă mingea a ricoșat
    /// și același jucător mută din nou.
    @discardableResult
    mutating func play(_ d: Int) -> Bool {
        let target = PaperField.neighbor[ball][d]
        let visited = isVisited(target)
        used[ball] |= 1 << UInt8(d)
        used[target] |= 1 << UInt8(7 - d)
        ball = target
        if let who = PaperField.scorer(target) {
            winner = who
            byGoal = true
            return false
        }
        if !visited { turn = 1 - turn }
        if moves.isEmpty {
            // cel care trebuie să mute nu mai are nicio linie liberă: pierde
            winner = 1 - turn
            byGoal = false
            return false
        }
        return visited
    }
}

// MARK: - Robotul

enum PaperBot {
    /// Mutările robotului pentru rândul curent (una sau mai multe, dacă mingea ricoșează).
    /// Poate întoarce doar începutul lanțului; se cheamă din nou cât timp e tot rândul lui.
    /// Nivel 0: aproape la întâmplare. Nivel 1: alege cel mai bun capăt de lanț.
    /// Nivel 2: se uită și la cel mai bun răspuns al adversarului.
    static func plan<G: RandomNumberGenerator>(_ state: PaperState, level: Int, using rng: inout G) -> [Int] {
        let legal = state.moves
        guard !legal.isEmpty else { return [] }
        let me = state.turn
        if level <= 0 { return [easy(state, legal, using: &rng)] }

        var best = Int.min
        var choices: [[Int]] = []
        var s = state
        var path: [Int] = []
        var budget = level >= 2 ? 2500 : 1200
        explore(&s, me: me, path: &path, budget: &budget) { end, moves in
            var score: Int
            if let w = end.winner {
                // un gol sau un blocaj mai rapid e mai bun; o înfrângere mai târzie e mai puțin rea
                score = w == me ? 100_000 - moves.count : -100_000 + moves.count
            } else if end.turn == me {
                score = value(end, for: me) * 10 - 5   // lanț tăiat de limită: încă e rândul lui
            } else if level >= 2 {
                var reply = end
                var replyPath: [Int] = []
                var replyBudget = 350
                var worst = Int.max
                explore(&reply, me: 1 - me, path: &replyPath, budget: &replyBudget) { after, _ in
                    let v: Int
                    if let w = after.winner { v = w == me ? 50_000 : -50_000 } else { v = value(after, for: me) * 10 }
                    worst = min(worst, v)
                }
                score = worst == Int.max ? value(end, for: me) * 10 : worst
            } else {
                score = value(end, for: me) * 10
            }
            score += Int.random(in: 0...3, using: &rng)
            if score > best { best = score; choices = [moves] } else if score == best { choices.append(moves) }
        }
        return choices.randomElement(using: &rng) ?? [legal[0]]
    }

    /// Cât de bună e poziția pentru `p`: mingea aproape de poarta adversă și departe de a lui.
    static func value(_ s: PaperState, for p: Int) -> Int {
        PaperField.distance(s.ball, toGoalOf: 1 - p) - PaperField.distance(s.ball, toGoalOf: p)
    }

    private static func easy<G: RandomNumberGenerator>(_ s: PaperState, _ legal: [Int], using rng: inout G) -> Int {
        let me = s.turn
        // golul se dă; autogolul se evită cât se poate
        if let goal = legal.first(where: { PaperField.scorer(PaperField.neighbor[s.ball][$0]) == me }) { return goal }
        let safe = legal.filter { PaperField.scorer(PaperField.neighbor[s.ball][$0]) == nil }
        let pool = safe.isEmpty ? legal : safe
        if Int.random(in: 0..<10, using: &rng) < 5 {
            let d = pool.map { PaperField.distance(PaperField.neighbor[s.ball][$0], toGoalOf: me) }
            let nearest = d.min()!
            return zip(pool, d).filter { $0.1 == nearest }.map(\.0).randomElement(using: &rng)!
        }
        return pool.randomElement(using: &rng)!
    }

    /// Parcurge toate lanțurile de mutări ale jucătorului `me` până când rândul trece la adversar,
    /// partida se termină sau se atinge limita de căutare. `visit` primește fiecare capăt de lanț.
    private static func explore(_ s: inout PaperState, me: Int, path: inout [Int], budget: inout Int,
                                visit: (PaperState, [Int]) -> Void) {
        for d in 0..<8 where s.canPlay(d) {
            if budget <= 0 { return }
            budget -= 1
            let ball = s.ball, turn = s.turn
            let target = PaperField.neighbor[ball][d]
            s.play(d)
            path.append(d)
            if s.winner != nil || s.turn != me || budget <= 0 {
                visit(s, path)
            } else {
                explore(&s, me: me, path: &path, budget: &budget, visit: visit)
            }
            path.removeLast()
            s.used[ball] &= ~(1 << UInt8(d))
            s.used[target] &= ~(1 << UInt8(7 - d))
            s.ball = ball
            s.turn = turn
            s.winner = nil
            s.byGoal = false
        }
    }
}

// MARK: - Partida

struct PaperSettings: Equatable {
    /// true = cu calculatorul (tu ești albastru și ataci poarta de sus), false = în doi, pe același telefon.
    var vsBot = true
    /// 0 ușor, 1 mediu, 2 greu.
    var level = 1
}

struct PaperLine: Identifiable, Equatable {
    let id: Int
    let from: Int
    let to: Int
    let player: Int
}

@MainActor
final class PaperEngine: ObservableObject {
    @Published private(set) var state = PaperState()
    @Published private(set) var lines: [PaperLine] = []
    @Published private(set) var round = 1
    @Published private(set) var wins = [0, 0]
    /// Ultima mutare a fost un ricoșeu: același jucător mai mută o dată.
    @Published private(set) var bounced = false
    /// Crește la fiecare mutare; ecranul îl folosește ca să pornească mutarea robotului.
    @Published private(set) var moves = 0

    let settings: PaperSettings
    let human = 0
    private var starter = 0
    private var plan: [Int] = []

    init(settings: PaperSettings = PaperSettings()) {
        self.settings = settings
    }

    var isOver: Bool { state.winner != nil }
    var botTurn: Bool { settings.vsBot && !isOver && state.turn != human }

    /// Punctele în care se poate muta acum mingea, cu direcția fiecăruia.
    var targets: [(node: Int, dir: Int)] {
        guard !isOver, !botTurn else { return [] }
        return state.moves.map { (PaperField.neighbor[state.ball][$0], $0) }
    }

    /// Mutarea jucătorului (în doi: a celui aflat la rând).
    func play(dir: Int) {
        guard !botTurn, state.canPlay(dir) else { return }
        step(dir)
    }

    /// O mutare a robotului, dacă e rândul lui. Lanțurile cu ricoșeu se joacă pas cu pas.
    func playBotStep() {
        guard botTurn else { return }
        if plan.isEmpty {
            var rng = SystemRandomNumberGenerator()
            plan = PaperBot.plan(state, level: settings.level, using: &rng)
        }
        guard !plan.isEmpty else { return }
        let d = plan.removeFirst()
        guard state.canPlay(d) else { plan = []; return }
        step(d)
        if !botTurn { plan = [] }
    }

    func nextRound() {
        guard isOver else { return }
        round += 1
        starter = 1 - starter
        var fresh = PaperState()
        fresh.turn = starter
        state = fresh
        lines = []
        plan = []
        bounced = false
        moves += 1
    }

    private func step(_ d: Int) {
        let from = state.ball, player = state.turn
        bounced = state.play(d)
        lines.append(PaperLine(id: lines.count, from: from, to: state.ball, player: player))
        moves += 1
        if let w = state.winner { wins[w] += 1 }
    }

    /// Pentru capturi: o partidă începută, cu tine la mutare.
    static func demo() -> PaperEngine {
        let e = PaperEngine(settings: PaperSettings(vsBot: true, level: 2))
        var rng = WallRandom(seed: 11)
        var guardCount = 0
        while (e.lines.count < 22 || e.state.turn != 0), !e.isOver, guardCount < 200 {
            guardCount += 1
            let plan = PaperBot.plan(e.state, level: 1, using: &rng)
            guard let d = plan.first else { break }
            // în demonstrație nu se dă gol: partida trebuie să rămână în desfășurare
            let safe = e.state.moves.filter { PaperField.scorer(PaperField.neighbor[e.state.ball][$0]) == nil }
            guard let move = safe.contains(d) ? d : safe.first else { break }
            e.step(move)
        }
        e.wins = [2, 1]
        e.round = 4
        return e
    }
}
