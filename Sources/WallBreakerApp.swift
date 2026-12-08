import SwiftUI

@main
struct WallBreakerApp: App {
    init() {
        if Launch.isStress { Launch.runStress() }
        if Launch.shot != nil { WallProgress.demo = Launch.demoProgress() }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let shot = Launch.shot, shot >= 2 {
                    Launch.screen(for: shot)
                } else {
                    NavigationStack { HomeView() }
                }
            }
            .preferredColorScheme(.dark)
            .tint(Theme.primary)
        }
    }
}

/// Pornirile speciale: capturile din App Store (`-shot N -AppleLanguages "(de)"`) și testul de anduranță (`-stress`).
/// 1 ecranul principal · 2 meci în desfășurare · 3 lista de meciuri din 2026 · 4 final de meci cu marcatori
@MainActor
enum Launch {
    static var shot: Int? {
        let n = UserDefaults.standard.integer(forKey: "shot")
        return n > 0 ? n : nil
    }

    static var isStress: Bool { ProcessInfo.processInfo.arguments.contains("-stress") }

    @ViewBuilder
    static func screen(for shot: Int) -> some View {
        switch shot {
        case 2: WallGameView(match: find(1986, "AR", "ENG"), seed: 1986, aim: 1.15, progress: 0.66)
        case 3: NavigationStack { WallEditionView(edition: WallEdition.all.count - 1) }
        case 4: WallGameView(match: find(2022, "AR", "FR"), seed: 2022, aim: nil, progress: 0.9, won: true)
        default: NavigationStack { HomeView() }
        }
    }

    static func find(_ year: Int, _ home: String, _ away: String) -> WallMatch {
        WallMatches.all.last { $0.year == year && $0.home == home && $0.away == away } ?? WallMatches.all[0]
    }

    /// Progresul arătat în capturi: 2026 terminat, o parte din 2022 jucată.
    static func demoProgress() -> [String: Int] {
        var out: [String: Int] = [:]
        let all = WallMatches.byEdition
        guard all.count >= 2 else { return out }
        for (i, m) in all[all.count - 1].enumerated() { out[m.key] = [3, 2, 3, 3, 1][i % 5] }
        for (i, m) in all[all.count - 2].prefix(9).enumerated() { out[m.key] = [3, 3, 2][i % 3] }
        return out
    }

    // MARK: Test de anduranță

    /// Verifică datele tuturor meciurilor și joacă zece partide cu un robot care trage la întâmplare.
    /// Rezultatul ajunge în Documents/stress.txt, de unde îl citește scripts/ci/stress.sh.
    static func runStress() {
        var games = 0, won = 0, shots = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }

        let all = WallMatches.all
        if all.count != WallMatchData.count { fail("meciuri citite: \(all.count) din \(WallMatchData.count)") }
        if WallMatches.byEdition.contains(where: { $0.isEmpty }) { fail("ediție fără meciuri") }
        var scorers = 0
        for m in all {
            let final = m.score(atMinute: 200)
            if final.home != m.homeGoals || final.away != m.awayGoals { fail("golurile nu dau scorul: \(m.key)") }
            if m.goals.contains(where: { $0.minute > m.duration }) { fail("gol după ultimul minut: \(m.key)") }
            if m.hasShootout, m.homePens == m.awayPens { fail("departajare fără câștigător: \(m.key)") }
            if WallText.team(m.home).isEmpty || WallText.team(m.away).isEmpty { fail("echipă fără nume: \(m.key)") }
            scorers += m.goals.filter { !$0.scorer.isEmpty }.count
        }

        // deblocarea: doar 2026 e deschis la început, iar finala lui deschide 2022
        let last = WallMatches.byEdition.count - 1
        var progress: [String: Int] = [:]
        if (0..<last).contains(where: { WallProgress.isEditionUnlocked($0, in: progress) }) { fail("ediție veche deschisă de la început") }
        if !WallProgress.isEditionUnlocked(last, in: progress) { fail("2026 nu e deschis") }
        if WallProgress.currentEdition(in: progress) != last { fail("ediția curentă nu e 2026") }
        if let final = WallMatches.byEdition[last].last {
            progress[final.key] = 1
            if !WallProgress.isEditionUnlocked(last - 1, in: progress) { fail("finala nu deschide ediția dinainte") }
            if WallProgress.isEditionUnlocked(last - 2, in: progress) { fail("s-au deschis două ediții deodată") }
        }
        // meciul zilei: un an întreg fără repetări
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 12)) ?? Date()
        let year = Set((0..<365).map { WallDaily.match(on: calendar.date(byAdding: .day, value: $0, to: day) ?? day).id })
        if year.count != 365 { fail("meciul zilei se repetă: \(year.count) meciuri diferite în 365 de zile") }

        // câte un meci de grupă și finala din cinci ediții
        var picks: [WallMatch] = []
        for e in [0, 6, 12, 18, last] where e < WallMatches.byEdition.count {
            let list = WallMatches.byEdition[e]
            if let first = list.first { picks.append(first) }
            if let final = list.last { picks.append(final) }
        }
        for (k, match) in picks.enumerated() {
            let e = WallEngine(match: match, seed: UInt64(k + 1))
            var rng = WallRandom(seed: UInt64(1000 + k))
            let start = e.ballCount
            var lastProgress = 0.0
            while e.phase == .aiming, e.shots < 300 {
                e.shoot(angle: Double.random(in: 0.35...(Double.pi - 0.35), using: &rng))
                if !e.finishTurn() { fail("salvă neterminată: \(match.key)"); break }
                if e.progress < lastProgress { fail("progresul a scăzut: \(match.key)") }
                lastProgress = e.progress
            }
            games += 1; shots += e.shots
            if e.phase == .won {
                won += 1
                if e.stars < 1 { fail("fără stele la victorie: \(match.key)") }
                if e.score.home != match.homeGoals || e.score.away != match.awayGoals { fail("scor final greșit: \(match.key)") }
            } else if e.phase != .lost {
                fail("partidă neterminată: \(match.key), faza \(e.phase)")
            }
            if e.ballCount < start { fail("mingi pierdute: \(match.key)") }
            if e.wavesSpawned > e.totalWaves { fail("prea multe rânduri: \(match.key)") }
        }

        let line = errors.isEmpty
            ? "ZIDUL OK: \(all.count) meciuri verificate, \(scorers) goluri cu marcator, \(games) partide, \(won) câștigate, \(shots) salve"
            : "ZIDUL FAIL: \(games) partide\n" + errors.joined(separator: "\n")
        let text = (errors.isEmpty ? "STRESS OK" : "STRESS FAIL") + "\n" + line
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("stress.txt")
        try? text.write(to: url, atomically: true, encoding: .utf8)
        print(text)
    }
}
