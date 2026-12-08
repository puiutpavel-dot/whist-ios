import Foundation

/// Un meci dintr-un turneu final, ca nivel de joc. Datele vin din `WallMatchData` (generat).
struct WallMatch: Identifiable, Equatable {
    enum Stage: String {
        case group = "G", secondGroup = "G2", finalRound = "FR", r32 = "R32", r16 = "R16"
        case quarter = "QF", semi = "SF", third = "P3", final = "F"

        /// Cât de greu e nivelul față de un meci de grupă.
        var weight: Int {
            switch self {
            case .group: return 0
            case .secondGroup, .finalRound, .r32, .r16: return 1
            case .quarter: return 2
            case .semi, .third: return 3
            case .final: return 4
            }
        }
    }

    struct Goal: Equatable {
        let minute: Int
        /// Golul contează pentru echipa-gazdă (prima din afiș).
        let home: Bool
        let scorer: String
        let ownGoal: Bool
        let penalty: Bool
    }

    /// Poziția în lista tuturor meciurilor.
    let id: Int
    let year: Int
    /// Indexul ediției (0 = 1930).
    let edition: Int
    /// Al câtelea meci din ediție (de la 0), în ordine cronologică.
    let number: Int
    let stage: Stage
    let replay: Bool
    let group: String
    let home: String
    let away: String
    let homeGoals: Int
    let awayGoals: Int
    /// 0 = timp regulamentar, 1 = prelungiri, 2 = lovituri de departajare.
    let extra: Int
    let homePens: Int
    let awayPens: Int
    let goals: [Goal]

    /// Cheia sub care se salvează stelele.
    var key: String { "\(year)-\(number)" }
    var duration: Int { extra > 0 ? 120 : 90 }
    var hasShootout: Bool { extra == 2 }

    /// Scorul la un anumit minut al meciului.
    func score(atMinute minute: Int) -> (home: Int, away: Int) {
        var h = 0, a = 0
        for g in goals where g.minute <= minute {
            if g.home { h += 1 } else { a += 1 }
        }
        return (h, a)
    }

    /// Ultimul gol marcat până la minutul dat.
    func lastGoal(atMinute minute: Int) -> Goal? {
        goals.last { $0.minute <= minute }
    }

    /// Golurile marcate până la minutul dat, în ordine.
    func goals(untilMinute minute: Int) -> [Goal] {
        goals.filter { $0.minute <= minute }
    }
}

enum WallMatches {
    static let all: [WallMatch] = parse()

    /// Meciurile grupate pe ediții, în ordinea din `WallEdition.all`.
    static let byEdition: [[WallMatch]] = {
        var out = [[WallMatch]](repeating: [], count: WallEdition.all.count)
        for m in all { out[m.edition].append(m) }
        return out
    }()

    static func next(after match: WallMatch) -> WallMatch? {
        let list = byEdition[match.edition]
        return match.number + 1 < list.count ? list[match.number + 1] : nil
    }

    private static func parse() -> [WallMatch] {
        let years = WallEdition.all.map(\.year)
        var counters = [Int](repeating: 0, count: years.count)
        var out: [WallMatch] = []
        out.reserveCapacity(WallMatchData.count)
        for line in WallMatchData.raw.split(separator: "\n") {
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard f.count == 10, let year = Int(f[0]), let edition = years.firstIndex(of: year),
                  let hg = Int(f[5]), let ag = Int(f[6]), let extra = Int(f[7]) else { continue }
            let replay = f[1].hasSuffix("*")
            guard let stage = WallMatch.Stage(rawValue: replay ? String(f[1].dropLast()) : f[1]) else { continue }
            let pens = f[8].split(separator: "-").compactMap { Int($0) }
            let goals: [WallMatch.Goal] = f[9].split(separator: ";").compactMap { token in
                let g = token.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
                guard g.count == 4, let minute = Int(g[0]) else { return nil }
                return WallMatch.Goal(minute: minute, home: g[1] == "h", scorer: g[2],
                                      ownGoal: g[3].contains("o"), penalty: g[3].contains("p"))
            }
            out.append(WallMatch(id: out.count, year: year, edition: edition, number: counters[edition],
                                 stage: stage, replay: replay, group: f[2], home: f[3], away: f[4],
                                 homeGoals: hg, awayGoals: ag, extra: extra,
                                 homePens: pens.count == 2 ? pens[0] : 0, awayPens: pens.count == 2 ? pens[1] : 0,
                                 goals: goals))
            counters[edition] += 1
        }
        return out
    }
}
