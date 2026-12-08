import Foundation

/// Football Wall Breaker — joc de îndemânare cu mingi și cărămizi, câte un nivel pentru fiecare meci
/// al turneelor finale de fotbal din 1930 până în 2026. Tragi o salvă de mingi, fiecare lovitură scade
/// un punct din cărămidă, iar după fiecare salvă zidul coboară un rând. Scorul meciului înaintează odată
/// cu zidul spart. Câștigi când ai spart tot zidul; pierzi dacă ajunge jos.
///
/// Motorul e separat de ecran: lucrează în „unități de teren” (o cărămidă = 1 × 1) și nu știe de SwiftUI,
/// ca să poată fi rulat și de testul de anduranță.

// MARK: - Edițiile (date istorice)

struct WallEdition {
    let year: Int
    /// Țările-gazdă: coduri de țară ISO (sau ENG / FRG pentru echipele fără cod de țară actual).
    let hosts: [String]

    static let all: [WallEdition] = [
        WallEdition(year: 1930, hosts: ["UY"]), WallEdition(year: 1934, hosts: ["IT"]),
        WallEdition(year: 1938, hosts: ["FR"]), WallEdition(year: 1950, hosts: ["BR"]),
        WallEdition(year: 1954, hosts: ["CH"]), WallEdition(year: 1958, hosts: ["SE"]),
        WallEdition(year: 1962, hosts: ["CL"]), WallEdition(year: 1966, hosts: ["ENG"]),
        WallEdition(year: 1970, hosts: ["MX"]), WallEdition(year: 1974, hosts: ["FRG"]),
        WallEdition(year: 1978, hosts: ["AR"]), WallEdition(year: 1982, hosts: ["ES"]),
        WallEdition(year: 1986, hosts: ["MX"]), WallEdition(year: 1990, hosts: ["IT"]),
        WallEdition(year: 1994, hosts: ["US"]), WallEdition(year: 1998, hosts: ["FR"]),
        WallEdition(year: 2002, hosts: ["KR", "JP"]), WallEdition(year: 2006, hosts: ["DE"]),
        WallEdition(year: 2010, hosts: ["ZA"]), WallEdition(year: 2014, hosts: ["BR"]),
        WallEdition(year: 2018, hosts: ["RU"]), WallEdition(year: 2022, hosts: ["QA"]),
        WallEdition(year: 2026, hosts: ["CA", "MX", "US"]),
    ]
}

// MARK: - Piesele de pe teren

struct WallBlock: Identifiable {
    enum Kind { case brick, keeper, extraBall }
    let id: Int
    var col: Int
    var row: Int
    var hp: Int
    let maxHp: Int
    let kind: Kind
    /// Momentul ultimei lovituri (timpul motorului), pentru licărirea de pe ecran.
    var hitAt: Double = -10
}

struct WallBall {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var active: Bool
}

struct WallBurst: Identifiable {
    let id: Int
    let x: Double
    let y: Double
    let at: Double
    let gold: Bool
}

/// Generator simplu cu sămânță, ca nivelurile din capturi și din test să fie mereu aceleași.
struct WallRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: - Motorul

final class WallEngine {
    enum Phase: Equatable { case aiming, flying, won, lost }

    // Terenul, în unități (o cărămidă = 1 × 1)
    static let cols = 7
    static let rows = 9
    static let width = Double(cols)
    /// Linia de pe care pleacă și pe care aterizează mingile.
    static let launchY = Double(rows) + 0.55
    static let height = Double(rows) + 1.0
    static let radius = 0.17
    static let speed = 15.0
    static let step = 1.0 / 120.0
    static let launchGap = 0.075
    /// Unghiul minim față de orizontală, ca mingea să nu rămână la nesfârșit între pereți.
    static let minAngle = 0.16

    let match: WallMatch
    /// Indexul ediției (0 = 1930): dă greutatea de bază a nivelului.
    let level: Int
    let edition: WallEdition
    let totalWaves: Int

    private(set) var phase: Phase = .aiming
    private(set) var blocks: [WallBlock] = []
    private(set) var balls: [WallBall] = []
    private(set) var bursts: [WallBurst] = []
    private(set) var launcherX = WallEngine.width / 2
    private(set) var ballCount: Int
    private(set) var wavesSpawned = 0
    private(set) var shots = 0
    private(set) var bricksBroken = 0
    /// Cel mai de jos rând atins de zid (pentru stele).
    private(set) var lowestRow = 0
    private(set) var time = 0.0
    /// Câte mingi mai sunt de lansat în salva curentă.
    private(set) var toLaunch = 0

    /// Punctele de cărămidă apărute și cele deja lovite, pentru cât din meci „s-a jucat”.
    private var hpSpawned = 0
    private var hpDone = 0
    private var bestProgress = 0.0

    private var rng: WallRandom
    private var nextId = 1
    private var pendingBalls = 0
    private var aimX = 0.0
    private var aimY = -1.0
    private var launchClock = 0.0
    private var turnClock = 0.0
    private var landedX: Double?
    private var carry = 0.0
    /// Indexul cărămizii din fiecare căsuță (-1 = liber), refăcut când se schimbă zidul.
    private var grid = [Int](repeating: -1, count: WallEngine.cols * WallEngine.rows)

    init(match: WallMatch, seed: UInt64? = nil) {
        self.match = match
        let l = max(0, min(WallEdition.all.count - 1, match.edition))
        level = l
        edition = WallEdition.all[l]
        totalWaves = WallEngine.waves(for: match)
        ballCount = WallEngine.startBalls(for: l)
        rng = WallRandom(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        // zidul pornește cu trei rânduri
        for _ in 0..<3 { descend() }
    }

    // MARK: Dificultate

    /// Meciurile de grupă sunt scurte; fazele eliminatorii și edițiile noi au ziduri mai lungi.
    static func waves(for match: WallMatch) -> Int { 5 + match.stage.weight + match.edition / 5 }
    static func startBalls(for level: Int) -> Int { 5 + level * 2 }

    /// Stelele câștigate: cu cât zidul a coborât mai puțin, cu atât mai multe.
    var stars: Int {
        guard phase == .won else { return 0 }
        if lowestRow <= WallEngine.rows - 4 { return 3 }
        if lowestRow <= WallEngine.rows - 3 { return 2 }
        return 1
    }

    /// Cât din zid a fost spart, între 0 și 1 (nu scade niciodată).
    var progress: Double { phase == .won ? 1 : bestProgress }

    /// Minutul de joc la care a ajuns meciul.
    var minute: Int { min(match.duration, Int(progress * Double(match.duration))) }

    /// Scorul meciului la minutul curent.
    var score: (home: Int, away: Int) {
        phase == .won ? (match.homeGoals, match.awayGoals) : match.score(atMinute: minute)
    }

    var bricksLeft: Int { blocks.reduce(0) { $0 + ($1.kind == .extraBall ? 0 : 1) } }
    var wavesLeft: Int { totalWaves - wavesSpawned }
    /// Mingile pe care le vei avea la salva următoare.
    var nextBallCount: Int { ballCount + pendingBalls }

    // MARK: Comenzi

    /// Unghiul de tragere pentru un punct atins pe teren (nil dacă punctul e sub linia de lansare).
    func angle(toward x: Double, _ y: Double) -> Double? {
        let dx = x - launcherX
        let dy = WallEngine.launchY - y
        guard dy > 0.05 || abs(dx) > 0.05 else { return nil }
        return WallEngine.clamp(angle: atan2(max(dy, 0.0001), dx))
    }

    static func clamp(angle: Double) -> Double {
        min(Double.pi - minAngle, max(minAngle, angle))
    }

    /// Lansează salva. `angle` e măsurat de la orizontală (0 = spre dreapta, π/2 = drept în sus).
    func shoot(angle: Double) {
        guard phase == .aiming else { return }
        let a = WallEngine.clamp(angle: angle)
        aimX = cos(a)
        aimY = -sin(a)
        toLaunch = ballCount
        balls.removeAll(keepingCapacity: true)
        launchClock = WallEngine.launchGap
        turnClock = 0
        landedX = nil
        shots += 1
        phase = .flying
    }

    /// Avansează jocul cu `dt` secunde (în pași ficși, ca fizica să nu depindă de numărul de cadre).
    func advance(_ dt: Double) {
        guard phase == .flying else {
            time += dt
            trimBursts()
            return
        }
        carry += min(dt, 0.25)
        while carry >= WallEngine.step, phase == .flying {
            carry -= WallEngine.step
            tick()
        }
        trimBursts()
    }

    /// Pentru capturi: arată meciul ca și cum o parte din zid ar fi fost deja spartă.
    func showProgress(_ p: Double) {
        bestProgress = min(0.99, max(0, p))
    }

    /// Pentru capturi: meciul apare câștigat, cu zidul rămas mereu sus (trei stele).
    func showWon() {
        phase = .won
    }

    /// Duce salva curentă până la capăt, fără animație (test de anduranță).
    func finishTurn(maxSteps: Int = 200_000) -> Bool {
        var n = 0
        while phase == .flying {
            tick()
            n += 1
            if n >= maxSteps { return false }
        }
        return true
    }

    // MARK: Un pas de fizică

    private func tick() {
        let dt = WallEngine.step
        time += dt
        turnClock += dt

        if toLaunch > 0 {
            launchClock += dt
            if launchClock >= WallEngine.launchGap {
                launchClock = 0
                toLaunch -= 1
                balls.append(WallBall(x: launcherX, y: WallEngine.launchY - WallEngine.radius,
                                      vx: aimX * WallEngine.speed, vy: aimY * WallEngine.speed, active: true))
            }
        }

        // după 14 secunde mingile sunt trase ușor în jos, ca salva să se termine sigur
        let pull = turnClock > 14 ? 10.0 * dt : 0
        let r = WallEngine.radius
        var anyActive = false

        for i in balls.indices where balls[i].active {
            var b = balls[i]
            if pull > 0 { b.vy = min(b.vy + pull, WallEngine.speed * 1.2) }
            b.x += b.vx * dt
            b.y += b.vy * dt

            if b.x < r { b.x = r; b.vx = abs(b.vx) }
            if b.x > WallEngine.width - r { b.x = WallEngine.width - r; b.vx = -abs(b.vx) }
            if b.y < r { b.y = r; b.vy = abs(b.vy) }

            if b.y >= WallEngine.launchY - r, b.vy > 0 {
                b.active = false
                b.y = WallEngine.launchY - r
                if landedX == nil { landedX = min(WallEngine.width - 0.5, max(0.5, b.x)) }
                balls[i] = b
                continue
            }

            collide(&b)

            // o minge aproape orizontală primește puțină înclinare
            let minV = WallEngine.speed * 0.09
            if abs(b.vy) < minV {
                b.vy = b.vy < 0 ? -minV : minV
            }
            balls[i] = b
            anyActive = true
        }

        if bricksLeft == 0, wavesLeft == 0 {
            phase = .won
            return
        }
        if toLaunch == 0, !anyActive { endTurn() }
    }

    /// Ciocnirea unei mingi cu cărămizile din căsuțele pe care le atinge.
    private func collide(_ b: inout WallBall) {
        let r = WallEngine.radius
        let c0 = max(0, Int(floor(b.x - r))), c1 = min(WallEngine.cols - 1, Int(floor(b.x + r)))
        let r0 = max(0, Int(floor(b.y - r))), r1 = min(WallEngine.rows - 1, Int(floor(b.y + r)))
        guard c0 <= c1, r0 <= r1 else { return }
        for row in r0...r1 {
            for col in c0...c1 {
                let idx = grid[row * WallEngine.cols + col]
                guard idx >= 0 else { continue }
                let block = blocks[idx]

                if block.kind == .extraBall {
                    let dx = b.x - (Double(col) + 0.5), dy = b.y - (Double(row) + 0.5)
                    if dx * dx + dy * dy < (0.3 + r) * (0.3 + r) {
                        pendingBalls += 1
                        addBurst(x: Double(col) + 0.5, y: Double(row) + 0.5, gold: true)
                        remove(at: idx)
                        return
                    }
                    continue
                }

                let inset = 0.04
                let left = Double(col) + inset, right = Double(col) + 1 - inset
                let top = Double(row) + inset, bottom = Double(row) + 1 - inset
                let px = min(right, max(left, b.x)), py = min(bottom, max(top, b.y))
                var nx = b.x - px, ny = b.y - py
                let d2 = nx * nx + ny * ny
                guard d2 < r * r else { continue }

                if d2 < 1e-9 {
                    // centrul mingii e în cărămidă: o scoatem pe drumul cel mai scurt
                    let toL = b.x - left, toR = right - b.x, toT = b.y - top, toB = bottom - b.y
                    let m = min(toL, toR, toT, toB)
                    if m == toL { b.x = left - r; b.vx = -abs(b.vx) }
                    else if m == toR { b.x = right + r; b.vx = abs(b.vx) }
                    else if m == toT { b.y = top - r; b.vy = -abs(b.vy) }
                    else { b.y = bottom + r; b.vy = abs(b.vy) }
                } else {
                    let d = d2.squareRoot()
                    nx /= d; ny /= d
                    b.x += nx * (r - d)
                    b.y += ny * (r - d)
                    if abs(nx) > abs(ny) {
                        b.vx = nx > 0 ? abs(b.vx) : -abs(b.vx)
                    } else {
                        b.vy = ny > 0 ? abs(b.vy) : -abs(b.vy)
                    }
                }

                blocks[idx].hp -= 1
                blocks[idx].hitAt = time
                hpDone += 1
                updateProgress()
                if blocks[idx].hp <= 0 {
                    bricksBroken += 1
                    addBurst(x: Double(col) + 0.5, y: Double(row) + 0.5, gold: block.kind == .keeper)
                    remove(at: idx)
                }
                return
            }
        }
    }

    // MARK: Sfârșit de salvă

    private func endTurn() {
        balls.removeAll(keepingCapacity: true)
        if let x = landedX { launcherX = x }
        ballCount += pendingBalls
        pendingBalls = 0
        if bricksLeft == 0, wavesLeft == 0 {
            phase = .won
            return
        }
        descend()
        if blocks.contains(where: { $0.kind != .extraBall && $0.row >= WallEngine.rows - 1 }) {
            phase = .lost
        } else {
            phase = .aiming
        }
    }

    /// Zidul coboară un rând și, dacă mai sunt rânduri de adus, apare unul nou sus.
    private func descend() {
        for i in blocks.indices { blocks[i].row += 1 }
        // mingile-bonus care au ajuns jos se pierd
        blocks.removeAll { $0.kind == .extraBall && $0.row >= WallEngine.rows - 1 }
        if wavesSpawned < totalWaves { spawnRow() }
        lowestRow = max(lowestRow, blocks.filter { $0.kind != .extraBall }.map(\.row).max() ?? 0)
        rebuildGrid()
    }

    private func spawnRow() {
        wavesSpawned += 1
        let wave = wavesSpawned
        let last = wave == totalWaves
        let density = min(0.62, 0.42 + 0.012 * Double(level))
        var filled = (0..<WallEngine.cols).map { _ in Double.random(in: 0..<1, using: &rng) < density }
        if !filled.contains(true) { filled[Int.random(in: 0..<WallEngine.cols, using: &rng)] = true }
        if !filled.contains(false) { filled[Int.random(in: 0..<WallEngine.cols, using: &rng)] = false }

        // cărămizile cresc odată cu rândul și cu nivelul (valori alese prin simulare: primele niveluri iertătoare)
        let base = max(1, Int(((0.45 + 0.008 * Double(level)) * Double(WallEngine.startBalls(for: level) + wave)).rounded()))
        let taken = filled.indices.filter({ filled[$0] })
        let keeperCol: Int? = last ? taken.randomElement(using: &rng) : nil
        for col in 0..<WallEngine.cols where filled[col] {
            let hp: Int
            let kind: WallBlock.Kind
            if col == keeperCol {
                hp = base * 2
                kind = .keeper
            } else {
                hp = max(1, Int((Double(base) * Double.random(in: 0.55...1.0, using: &rng)).rounded()))
                kind = .brick
            }
            blocks.append(WallBlock(id: nextId, col: col, row: 1, hp: hp, maxHp: hp, kind: kind))
            nextId += 1
            hpSpawned += hp
        }
        // o minge în plus, într-o căsuță liberă (nu pe ultimul rând: n-ai mai avea când s-o folosești)
        let free = filled.indices.filter({ !filled[$0] })
        if !last, let col = free.randomElement(using: &rng) {
            blocks.append(WallBlock(id: nextId, col: col, row: 1, hp: 1, maxHp: 1, kind: .extraBall))
            nextId += 1
        }
    }

    // MARK: Utilitare

    /// Punctele lovite din totalul estimat al zidului (rândurile care încă n-au apărut se socotesc la media de până acum).
    private func updateProgress() {
        guard wavesSpawned > 0, hpSpawned > 0 else { return }
        let expected = Double(hpSpawned) * Double(totalWaves) / Double(wavesSpawned)
        let p = min(0.99, Double(hpDone) / max(1, expected))
        if p > bestProgress { bestProgress = p }
    }

    private func remove(at index: Int) {
        blocks.remove(at: index)
        rebuildGrid()
    }

    private func rebuildGrid() {
        for i in grid.indices { grid[i] = -1 }
        for (i, b) in blocks.enumerated() where b.row >= 0 && b.row < WallEngine.rows {
            grid[b.row * WallEngine.cols + b.col] = i
        }
    }

    private func addBurst(x: Double, y: Double, gold: Bool) {
        bursts.append(WallBurst(id: nextId, x: x, y: y, at: time, gold: gold))
        nextId += 1
    }

    private func trimBursts() {
        if !bursts.isEmpty { bursts.removeAll { time - $0.at > 0.5 } }
    }
}

// MARK: - Progresul salvat

/// Stelele câștigate la fiecare meci și regulile de deblocare: jocul pornește din 2026 și merge înapoi în timp.
enum WallProgress {
    private static let key = "wall.match.stars"
    /// Pentru capturi: progres de demonstrație, fără să atingă ce e salvat pe telefon.
    static var demo: [String: Int]?

    /// Stelele câștigate, pe cheia meciului („2026-0”).
    static var stars: [String: Int] {
        demo ?? (UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:])
    }

    static func record(_ match: WallMatch, stars new: Int) {
        guard demo == nil else { return }
        var all = stars
        guard new > (all[match.key] ?? 0) else { return }
        all[match.key] = new
        UserDefaults.standard.set(all, forKey: key)
    }

    static func won(_ match: WallMatch, in stars: [String: Int]) -> Bool { (stars[match.key] ?? 0) > 0 }

    /// Ultima ediție (2026) e deschisă de la început. O ediție mai veche se deschide când ai câștigat
    /// finala ediției de după ea.
    static func isEditionUnlocked(_ edition: Int, in stars: [String: Int]) -> Bool {
        let all = WallMatches.byEdition
        guard all.indices.contains(edition) else { return false }
        if edition == all.count - 1 { return true }
        if let final = all[edition + 1].last, won(final, in: stars) { return true }
        return all[edition].contains { won($0, in: stars) }
    }

    /// Într-o ediție deschisă, meciurile se deschid pe rând, în ordinea în care s-au jucat.
    static func isUnlocked(_ match: WallMatch, in stars: [String: Int]) -> Bool {
        if won(match, in: stars) { return true }
        guard isEditionUnlocked(match.edition, in: stars) else { return false }
        if match.number == 0 { return true }
        return won(WallMatches.byEdition[match.edition][match.number - 1], in: stars)
    }

    /// Primul meci încă necâștigat dintr-o ediție (sau ultimul, dacă sunt toate câștigate).
    static func nextMatch(in edition: Int, stars: [String: Int]) -> WallMatch? {
        let list = WallMatches.byEdition[edition]
        return list.first { !won($0, in: stars) } ?? list.last
    }

    /// Ediția la care a ajuns jucătorul: cea mai veche ediție deschisă care mai are meciuri de câștigat.
    static func currentEdition(in stars: [String: Int]) -> Int {
        let all = WallMatches.byEdition
        for e in stride(from: all.count - 1, through: 0, by: -1) where isEditionUnlocked(e, in: stars) {
            if all[e].contains(where: { !won($0, in: stars) }) { return e }
        }
        return 0
    }

    static func editionsCompleted(in stars: [String: Int]) -> Int {
        WallMatches.byEdition.filter { list in list.allSatisfy { won($0, in: stars) } }.count
    }
}

// MARK: - Meciul zilei

/// Un meci pe zi, ales din toate edițiile, jucabil indiferent de ce e deblocat. Ține și șirul de zile câștigate.
enum WallDaily {
    private static let lastKey = "daily.lastWon"
    private static let streakKey = "daily.streak"
    private static let bestKey = "daily.best"
    private static let winsKey = "daily.wins"

    private static var calendar: Calendar { Calendar(identifier: .gregorian) }

    static func dayKey(_ date: Date = Date()) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Meciul unei zile: același pentru toată lumea, altul în fiecare zi, fără repetări timp de aproape trei ani.
    static func match(on date: Date = Date()) -> WallMatch {
        let all = WallMatches.all
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? Date(timeIntervalSince1970: 0)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: date)).day ?? 0
        let n = all.count
        // 389 e prim și nu împarte numărul de meciuri, deci zilele parcurg toate meciurile înainte să se repete
        let index = ((days % n + n) % n * 389 + 17) % n
        return all[index]
    }

    static var wonToday: Bool { UserDefaults.standard.string(forKey: lastKey) == dayKey() }
    static var wins: Int { UserDefaults.standard.integer(forKey: winsKey) }
    static var best: Int { UserDefaults.standard.integer(forKey: bestKey) }

    /// Zile câștigate la rând, socotite până azi sau ieri (altfel șirul s-a rupt).
    static var streak: Int {
        let last = UserDefaults.standard.string(forKey: lastKey)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()).map { dayKey($0) }
        guard last == dayKey() || (last != nil && last == yesterday) else { return 0 }
        return UserDefaults.standard.integer(forKey: streakKey)
    }

    static func recordWin() {
        guard WallProgress.demo == nil, !wonToday else { return }
        let d = UserDefaults.standard
        let next = streak + 1
        d.set(next, forKey: streakKey)
        d.set(max(next, d.integer(forKey: bestKey)), forKey: bestKey)
        d.set(d.integer(forKey: winsKey) + 1, forKey: winsKey)
        d.set(dayKey(), forKey: lastKey)
    }
}
