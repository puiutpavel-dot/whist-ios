import SwiftUI

/// Capturile din App Store (`-shot N -AppleLanguages "(de)"`) și testul de anduranță (`-stress`).
/// 1 meniul · 2 Whist: licitația cu sfat · 3 Whist: levată · 4 Remi: masa · 5 Remi: etalare sugerată
/// 6 Renț: alegerea jocului · 7 Renț: levată la Dame · 8 Renț: rândurile din Renț
/// 9 Avioane: hangarul · 10 Avioane: bătălia · 13, 14 Castelul · 17 Macao: masa · 18 Macao: cărți alese · 19 meniul Macao · 20 Canasta: masa · 21 meniul Canasta · 22 Kems: masa · 23 meniul Kems · 24 Șeptică · 25 Război · 26 Păcălici · 27 meniul Șeptică · 33 Sparge zidul · 34 meniul Sparge zidul · 35 X și 0 · 36 meniul X și 0 · 37 Țintar · 38 meniul Țintar · 39 Sparge zidul: meciurile unei ediții
@MainActor
enum AppShots {
    static var shot: Int? { WhistShots.shot }

    @ViewBuilder
    static func screen(for shot: Int) -> some View {
        switch shot {
        case 2: GameView(engine: WhistShots.engine(for: 2))
        case 3: GameView(engine: WhistShots.engine(for: 3))
        case 4: RemiShotScreen(shot: 2)
        case 5: RemiShotScreen(shot: 3)
        case 6, 7, 8: RentzGameView(engine: rentzEngine(for: shot))
        case 9, 10: AvioaneShotScreen(scene: shot == 9 ? "hangar" : "battle")
        case 11, 12: AvioaneShotScreen(scene: shot == 11 ? "home" : "victory") // doar pentru verificări
        case 13: CastelGameView(engine: castelEngine())
        case 14:
            let e = castelEngine()
            CastelGameView(engine: e, selected: e.legalActions(for: e.human).first { if case .attack = $0 { return true }; return false }?.card)
        case 15: IdeaView()                     // doar pentru verificări
        case 16: RentzMenuView()                // doar pentru verificări
        case 17: MacaoGameView(engine: macaoEngine(pending: true))
        case 18:
            let e = macaoEngine(pending: false)
            MacaoGameView(engine: e, selected: macaoPick(e))
        case 19: MacaoMenuView()                // doar pentru verificări
        case 20:
            let e = canastaEngine()
            CanastaGameView(engine: e, selected: canastaPick(e))
        case 21: CanastaMenuView()              // doar pentru verificări
        case 22:
            let e = kemsEngine()
            let pick = kemsPick(e)
            KemsGameView(engine: e, give: pick.give, take: pick.take)
        case 23: KemsMenuView()                 // doar pentru verificări
        case 24: SepticaGameView(engine: septicaEngine())
        case 25: RazboiGameView(engine: razboiEngine())
        case 26: PacaliciGameView(engine: pacaliciEngine())
        case 27: SepticaMenuView()              // doar pentru verificări
        case 28: CruceGameView(engine: cruceEngine())
        case 29:
            let e = tabinetEngine()
            let pick = tabinetPick(e)
            TabinetGameView(engine: e, card: pick.card, picked: pick.set)
        case 30: S66GameView(engine: s66Engine())
        case 31: CruceGameView(engine: cruceEngine(bidding: true))
        case 32: GoldenGoalRootView()           // meciul zilei, luat de pe internet
        case 33: WallGameView(match: wallDemoMatch(), seed: 1986, aim: 1.15, progress: 0.66)   // Sparge zidul: meci în desfășurare
        case 34: WallMenuView()                 // doar pentru verificări
        case 35: XOGameView(engine: XOEngine.demo())   // X și 0: mijloc de rundă
        case 36: XOMenuView()                   // doar pentru verificări
        case 37: TintarGameView(engine: TintarEngine.demo())   // Țintar: mijloc de partidă
        case 38: TintarMenuView()               // doar pentru verificări
        case 39: WallEditionView(edition: 12)   // Sparge zidul: meciurile din 1986
        case 40: PaperGameView(engine: PaperEngine.demo())   // Fotbal pe hârtie: partidă în desfășurare
        case 41: PaperMenuView()                // doar pentru verificări
        case 42: DraculaGameView(engine: DraculaEngine.demo())   // Dracula: sala mare, cu felinarul aprins
        case 43: DraculaMenuView()              // doar pentru verificări
        case 44: DraculaGameView(engine: DraculaEngine.demo(room: .courtyard))   // Dracula: curtea
        case 45: DraculaGameView(engine: DraculaEngine.demo(room: .library))     // Dracula: biblioteca
        default: HubView()
        }
    }

    /// Sparge zidul: sfertul de finală Argentina – Anglia din 1986.
    static func wallDemoMatch() -> WallMatch {
        WallMatches.all.first { $0.year == 1986 && $0.home == "AR" && $0.away == "ENG" } ?? WallMatches.all[0]
    }

    /// Castelul la mijlocul rundei: tu la rând, cu o minge în mână și castele pe jumătate ridicate.
    static func castelEngine() -> CastelEngine {
        for _ in 0..<200 {
            let e = CastelEngine(players: 3)
            let ok = e.fastForward { g in
                g.phase == .playing && g.current == g.human
                    && g.players[g.human].castle.count >= 3
                    && g.players.dropFirst().allSatisfy { $0.castle.count >= 2 }
                    && g.legalActions(for: g.human).contains { if case .attack = $0 { return true }; return false }
            }
            if ok { return e }
        }
        return CastelEngine(players: 3)
    }

    /// Cruce: e rândul tău, a treia carte din levată, cu atuul ales și câteva puncte strânse.
    static func cruceEngine(bidding: Bool = false) -> CruceEngine {
        for _ in 0..<400 {
            let e = CruceEngine()
            let ok = e.fastForward(maxSteps: 2000) { g in
                guard g.current == g.human else { return false }
                if bidding { return g.phase == .bidding && g.round >= 1 && g.highBid >= 1 }
                return g.phase == .playing && g.stage == .play && g.trick.count == 2 && g.points[0] + g.points[1] >= 30
                    && g.players[0].hand.count == 4 && g.highBid >= 2
            }
            if ok { return e }
        }
        return CruceEngine()
    }

    /// Tabinet în doi: e rândul tău și poți lua două cărți de pe masă cu una din mână.
    static func tabinetEngine() -> TabinetEngine {
        for _ in 0..<400 {
            let e = TabinetEngine()
            let ok = e.fastForward(maxSteps: 400) { g in
                guard g.phase == .playing, g.current == g.human, g.captured[0].count >= 6, g.captured[1].count >= 4 else { return false }
                return (4...6).contains(g.players[0].hand.count) && (4...7).contains(g.table.count) && tabinetPick(g).set.count == 2
            }
            if ok { return e }
        }
        return TabinetEngine()
    }

    static func tabinetPick(_ e: TabinetEngine) -> (card: Card?, set: [Card]) {
        guard e.phase == .playing, e.current == e.human,
              case .capture(let c, let set) = TabinetBot.choose(for: e.human, engine: e, mistakes: false) else { return (nil, []) }
        return (c, set)
    }

    /// 66: răspunzi la o carte, cu pachetul încă deschis și un anunț deja făcut.
    static func s66Engine() -> S66Engine {
        for _ in 0..<400 {
            let e = S66Engine()
            let ok = e.fastForward(maxSteps: 400) { g in
                g.phase == .playing && g.stage == .play && g.current == g.human && g.trick.count == 1
                    && g.stock.count >= 4 && g.points[0] >= 20 && g.points[1] >= 10 && g.round >= 1
            }
            if ok { return e }
        }
        return S66Engine()
    }

    /// Șeptică în patru: ai început levata, adversarii au tăiat-o și poți continua cu o tăietură.
    static func septicaEngine() -> SepticaEngine {
        for _ in 0..<400 {
            let e = SepticaEngine(settings: SepticaSettings(players: 4))
            let ok = e.fastForward(maxSteps: 3000) { g in
                g.phase == .playing && g.stage == .decide && g.current == g.human && g.trickPoints >= 2
                    && g.points.reduce(0, +) >= 2 && !g.stock.isEmpty
            }
            if ok { return e }
        }
        return SepticaEngine(settings: SepticaSettings(players: 4))
    }

    /// Război în doi, în plin război: trei cărți cu fața în jos și una cu fața în sus de fiecare parte.
    static func razboiEngine() -> RazboiEngine {
        for _ in 0..<400 {
            let e = RazboiEngine(settings: RazboiSettings(players: 2))
            let ok = e.fastForward(maxSteps: 400) { g in
                g.stage == .reveal && g.battles >= 6 && g.shown.allSatisfy { $0.count == 5 } && g.lastWinner == g.human
            }
            if ok { return e }
        }
        return RazboiEngine(settings: RazboiSettings(players: 2))
    }

    /// Păcălici în trei: e rândul tău să tragi și au mai rămas puține cărți.
    static func pacaliciEngine() -> PacaliciEngine {
        for _ in 0..<400 {
            let e = PacaliciEngine(players: 3)
            let ok = e.fastForward(maxSteps: 300) { g in
                guard g.phase == .playing, g.current == g.human, g.turns >= 4, !g.lastPair.isEmpty else { return false }
                let mine = g.players[g.human].hand
                return (4...7).contains(mine.count) && !mine.contains(where: PacaliciRules.isFool) && g.active.count == 3
            }
            if ok { return e }
        }
        return PacaliciEngine(players: 3)
    }

    /// Kems în patru: e rândul tău, ai trei la fel și a patra carte e pe masă.
    static func kemsEngine() -> KemsEngine {
        for _ in 0..<400 {
            let e = KemsEngine(settings: KemsSettings(players: 4))
            let ok = e.fastForward(maxSteps: 4000) { g in
                guard g.phase == .playing, g.current == g.human, g.turnCount >= 4 else { return false }
                let pick = kemsPick(g)
                guard pick.take.count == 1, let t = pick.take.first else { return false }
                return g.players[g.human].hand.filter { $0.rank == t.rank }.count == 3
            }
            if ok { return e }
        }
        return KemsEngine(settings: KemsSettings(players: 4))
    }

    /// Schimbul pe care l-ai face acum.
    static func kemsPick(_ e: KemsEngine) -> (give: [Card], take: [Card]) {
        guard e.phase == .playing, e.current == e.human,
              case .swap(let give, let take) = KemsBot.choose(for: e.human, engine: e, mistakes: false) else { return ([], []) }
        return (give, take)
    }

    /// Canasta în patru, la mijlocul rundei: e rândul tău, ai tras, iar pe masă sunt etalări de ambele părți.
    static func canastaEngine() -> CanastaEngine {
        for _ in 0..<200 {
            let e = CanastaEngine(settings: CanastaSettings(players: 4))
            let ok = e.fastForward { g in
                guard g.phase == .playing, g.current == g.human, g.stage == .play, !g.turnMelded else { return false }
                guard (7...12).contains(g.players[g.human].hand.count) else { return false }
                return g.melds[0].count >= 3 && g.melds[1].count >= 2 && g.melds[0].contains(where: \.isCanasta)
                    && !canastaPick(g).isEmpty
            }
            if ok { return e }
        }
        return CanastaEngine(settings: CanastaSettings(players: 4))
    }

    /// Cărțile pe care le-ai etala acum.
    static func canastaPick(_ e: CanastaEngine) -> [CanastaCard] {
        guard e.phase == .playing, e.stage == .play, e.current == e.human else { return [] }
        return CanastaBot.bestMeld(for: e.human, engine: e)?.cards ?? []
    }

    /// Macao la mijlocul rundei: tu la rând; cu `pending`, ai de răspuns la un 2 sau 3 și ai cu ce.
    static func macaoEngine(pending: Bool) -> MacaoEngine {
        for _ in 0..<300 {
            let e = MacaoEngine(settings: MacaoSettings(players: 4))
            let ok = e.fastForward { g in
                guard g.phase == .playing, g.current == g.human, g.turnCount >= 6 else { return false }
                let hand = g.players[g.human].hand
                guard (5...8).contains(hand.count), g.players.dropFirst().allSatisfy({ (2...7).contains($0.hand.count) }) else { return false }
                if pending { return g.pendingDraw > 0 && !g.playable(for: g.human).isEmpty }
                return g.pendingDraw == 0 && g.pendingSkip == 0 && macaoPick(g).count >= 2
            }
            if ok { return e }
        }
        return MacaoEngine(settings: MacaoSettings(players: 4))
    }

    /// Două cărți de aceeași valoare care pot fi puse împreună (fără cele care cer alegerea culorii).
    static func macaoPick(_ e: MacaoEngine) -> [Card] {
        let hand = e.players[e.human].hand
        for first in e.playable(for: e.human) where !MacaoRules.isJoker(first) && !e.isChanger(first) {
            let same = hand.filter { $0.rank == first.rank && $0 != first }
            if !same.isEmpty { return [first] + same }
        }
        return []
    }

    static func rentzEngine(for shot: Int) -> RentzEngine {
        for _ in 0..<80 {
            let e = RentzEngine(players: 4)
            let ok: Bool
            switch shot {
            case 6:
                ok = e.fastForward { $0.phase == .choosing && $0.chooser == $0.human && $0.dealIndex >= 4 }
            case 7:
                ok = e.fastForward { g in
                    g.phase == .playing && (g.game == .queens || g.game == .totals) && g.current == g.human
                        && g.trick.count >= 2 && g.players[g.human].hand.count >= 5
                }
            default:
                ok = e.fastForward { g in
                    g.phase == .playing && g.game == .rentz && g.current == g.human && g.rows.count >= 3
                        && g.players[g.human].hand.count >= 4 && !g.legalCards(for: g.human).isEmpty
                }
            }
            if ok { return e }
        }
        return RentzEngine(players: 4)
    }

    // MARK: Test de anduranță

    static func runStress() {
        var lines = [WhistShots.runStress(), rentzStress(), remiStress(), avioaneStress(), castelStress(), macaoStress(), canastaStress(), kemsStress(), septicaStress(), razboiStress(), pacaliciStress(), cruceStress(), tabinetStress(), s66Stress(), wallStress(), xoStress(), tintarStress(), paperStress(), draculaStress()]
        let ok = lines.allSatisfy { $0.contains(" OK") }
        lines.insert(ok ? "STRESS OK" : "STRESS FAIL", at: 0)
        let text = lines.joined(separator: "\n")
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("stress.txt")
        try? text.write(to: url, atomically: true, encoding: .utf8)
        print(text)
    }

    private static func rentzStress() -> String {
        var games = 0, steps = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        let variants = RentzScoring.Style.allCases.flatMap { st in
            [RentzGame.whist, .totalsPlus].map { RentzScoring(style: st, eighth: $0) }
        }
        for players in 3...6 {
            for k in 0..<32 {
                let e = RentzEngine(players: players, scoring: variants[k % variants.count])
                let done = e.fastForward(maxSteps: 100_000) { g in
                    steps += 1
                    _ = RentzBot.chooseGameTip(engine: g)
                    _ = g.legalCards(for: g.human)
                    if g.phase == .playing, g.game != .rentz, g.legalCards(for: g.current).isEmpty {
                        fail("fără cărți legale: joc \(g.dealIndex)")
                    }
                    return g.phase == .gameOver
                }
                games += 1
                if !done { fail("neterminat: \(players)p, jocul \(e.dealIndex), \(e.game?.rawValue ?? "-")") }
                if e.history.count != e.totalDeals { fail("istoric \(e.history.count) ≠ \(e.totalDeals)") }
                for p in e.players where p.chosen.count != e.games.count {
                    fail("\(p.name) a ales \(p.chosen.count) jocuri")
                }
                for r in e.history where r.game == .rentz {
                    if r.deltas.sorted(by: >) != (1...players).map({ RentzScore.rentzPlace($0, of: players) }) {
                        fail("Renț: locuri greșite \(r.deltas)")
                    }
                }
                for r in e.history where r.game == .tricks || r.game == .whist {
                    let sum = r.deltas.reduce(0, +)
                    let want = 8 * (r.game == .tricks ? RentzScore.trickMinus : RentzScore.trickPlus)
                    if sum != want { fail("\(r.game.rawValue): suma \(sum) ≠ \(want)") }
                }
                for r in e.history where r.game == .totals || r.game == .totalsPlus {
                    let s = e.scoring, suit = 15 - e.low
                    let full = s.kingOfHearts + 4 * s.queen + suit * s.diamond + 8 * s.trickMinus
                    let sum = r.deltas.reduce(0, +)
                    if sum != (r.game == .totals ? full : -full) { fail("\(r.game.rawValue): suma \(sum)") }
                }
            }
        }
        return errors.isEmpty ? "RENTZ OK: \(games) jocuri, \(steps) pași"
                              : "RENTZ FAIL: \(games) jocuri\n" + errors.joined(separator: "\n")
    }

    /// Avioane: botul trage pe table aleatorii până doboară toate avioanele (fără tragere de două ori, max 100 de focuri).
    private static func avioaneStress() -> String {
        var games = 0, shots = 0
        var errors: [String] = []
        for diff in Difficulty.allCases {
            for _ in 0..<60 {
                let planes = Board.randomLayout()
                if !Board.invalidPlaneIDs(planes).isEmpty && errors.count < 20 { errors.append("așezare invalidă") }
                var board = Board(planes: planes)
                var n = 0
                while !board.allDestroyed && n < 100 {
                    let c = Bot.chooseTarget(on: board, difficulty: diff)
                    if case .alreadyShot = board.receiveShot(at: c) {
                        if errors.count < 20 { errors.append("\(diff.rawValue): a tras de două ori în \(c.row),\(c.col)") }
                        break
                    }
                    n += 1
                }
                if !board.allDestroyed && errors.count < 20 { errors.append("\(diff.rawValue): joc neterminat după \(n) focuri") }
                games += 1; shots += n
            }
        }
        return errors.isEmpty ? "AVIOANE OK: \(games) jocuri, \(shots) focuri"
                              : "AVIOANE FAIL: \(games) jocuri\n" + errors.joined(separator: "\n")
    }

    private static func castelStress() -> String {
        var games = 0, rounds = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for diff in CastelDifficulty.allCases {
                for _ in 0..<20 {
                    let e = CastelEngine(players: players, difficulty: diff)
                    let done = e.fastForward(maxSteps: 60_000) { g in
                        let cards = g.deck.count + g.discardPile.count
                            + g.players.reduce(0) { $0 + $1.hand.count + $1.castle.count }
                        if cards != 52 { fail("\(cards) cărți în joc în loc de 52") }
                        for p in g.players {
                            for (i, c) in p.castle.enumerated() where !CastelRules.isQueen(c) && CastelRules.value(c) != i + 1 {
                                fail("\(p.name): nivelul \(i + 1) e \(c.label)")
                            }
                            if p.castle.count > CastelRules.levels { fail("castel prea înalt") }
                        }
                        if g.phase == .playing && g.legalActions(for: g.current).isEmpty { fail("fără mutări pentru \(g.current)") }
                        return g.phase == .gameOver
                    }
                    games += 1; rounds += e.history.count
                    if !done { fail("partidă neterminată: \(players)p") }
                    if !e.players.contains(where: { $0.score >= CastelRules.targetScore }) { fail("nimeni n-a ajuns la \(CastelRules.targetScore)") }
                }
            }
        }
        return errors.isEmpty ? "CASTEL OK: \(games) partide, \(rounds) runde"
                              : "CASTEL FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func macaoStress() -> String {
        var games = 0, rounds = 0, steps = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for variant in MacaoVariant.allCases {
                for diff in MacaoDifficulty.allCases {
                    for k in 0..<12 {
                        let target = [1, 3, 5][k % 3]
                        let e = MacaoEngine(settings: MacaoSettings(players: players, variant: variant, targetWins: target, difficulty: diff))
                        let done = e.fastForward(maxSteps: 400_000) { g in
                            steps += 1
                            let cards = g.deck.count + g.discardPile.count + g.players.reduce(0) { $0 + $1.hand.count }
                            if cards != MacaoRules.deckSize { fail("\(cards) cărți în joc în loc de \(MacaoRules.deckSize)") }
                            if g.discardPile.isEmpty { fail("teanc gol") }
                            if g.pendingDraw > 0 && g.pendingSkip > 0 { fail("pedeapsă dublă") }
                            if g.phase == .playing {
                                if g.players[g.current].waits > 0 { fail("la rând e cineva care stă") }
                                if g.players.contains(where: { $0.hand.isEmpty }) { fail("mână goală în timpul rundei") }
                                for c in g.playable(for: g.current) where !g.isLegal([c], for: g.current) { fail("carte permisă, dar refuzată") }
                                if g.current == g.human, case .play(let cs, let suit) = MacaoBot.choose(for: g.human, engine: g, mistakes: false) {
                                    if !g.isLegal(cs, for: g.human) { fail("sfat nepermis") }
                                    if g.needsSuit(cs) && suit == nil { fail("sfat fără culoare") }
                                }
                            }
                            return g.phase == .gameOver
                        }
                        games += 1; rounds += e.history.count
                        if !done { fail("partidă neterminată: \(players)p") }
                        if e.players.map(\.roundsWon).max() != target { fail("nimeni n-a ajuns la \(target) runde") }
                    }
                }
            }
        }
        return errors.isEmpty ? "MACAO OK: \(games) partide, \(rounds) runde, \(steps) mutări"
                              : "MACAO FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func canastaStress() -> String {
        var games = 0, hands = 0, steps = 0, outs = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for diff in MacaoDifficulty.allCases {
                for k in 0..<6 {
                    let target = [1500, 3000, 5000][k % 3]
                    let e = CanastaEngine(settings: CanastaSettings(players: players, target: target, difficulty: diff))
                    let done = e.fastForward(maxSteps: 400_000) { g in
                        steps += 1
                        let melded = g.melds.reduce(0) { $0 + $1.reduce(0) { $0 + $1.cards.count } }
                        let cards = g.stock.count + g.pile.count + melded + g.redThrees.reduce(0) { $0 + $1.count }
                            + g.players.reduce(0) { $0 + $1.hand.count }
                        if cards != CanastaRules.deckSize { fail("\(cards) cărți în joc în loc de \(CanastaRules.deckSize)") }
                        for t in 0..<g.teamCount {
                            for m in g.melds[t] {
                                if m.naturals < 2 || m.wilds > CanastaRules.maxWilds || m.cards.count < 3 { fail("etalare greșită la \(m.rank)") }
                                if m.cards.contains(where: { !$0.isWild && $0.rank != m.rank }) { fail("etalare amestecată") }
                            }
                            if Set(g.melds[t].map(\.rank)).count != g.melds[t].count { fail("două etalări de aceeași valoare") }
                        }
                        if g.players.contains(where: { $0.hand.contains(where: \.isRedThree) }) { fail("trei roșu în mână") }
                        if g.phase == .playing {
                            if g.players[g.current].hand.isEmpty { fail("la rând e cineva fără cărți") }
                            if g.stage == .play, g.current == g.human,
                               case .meld(let cs, let r) = CanastaBot.next(for: g.human, engine: g, mistakes: false),
                               g.meldRank(for: cs, onto: r, by: g.human) == nil { fail("sfat nepermis") }
                        }
                        return g.phase == .gameOver
                    }
                    games += 1; hands += e.history.count
                    outs += e.history.filter { $0.out != nil }.count
                    if !done { fail("partidă neterminată: \(players)p") }
                    for h in e.history {
                        if let o = h.out, h.teams[e.team(of: o)].canastaBonus == 0 {
                            fail("închidere fără canastă")
                        }
                    }
                }
            }
        }
        return errors.isEmpty ? "CANASTA OK: \(games) partide, \(hands) runde (\(outs) închise), \(steps) pași"
                              : "CANASTA FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func kemsStress() -> String {
        var games = 0, rounds = 0, steps = 0, draws = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...KemsRules.maxPlayers {
            for diff in MacaoDifficulty.allCases {
                for k in 0..<8 {
                    let target = [1, 3, 5][k % 3]
                    let e = KemsEngine(settings: KemsSettings(players: players, targetWins: target, difficulty: diff))
                    let done = e.fastForward(maxSteps: 2_000_000) { g in
                        steps += 1
                        if g.table.count != KemsRules.tableSize { fail("\(g.table.count) cărți pe masă") }
                        if g.players.contains(where: { $0.hand.count != KemsRules.handSize }) { fail("mână cu alt număr de cărți") }
                        let seen = g.table + g.stock + g.players.flatMap(\.hand)
                        if Set(seen).count != seen.count || seen.count > 52 { fail("cărți dublate") }
                        if g.phase == .playing {
                            if g.players.contains(where: { !$0.isHuman && KemsRules.isKems($0.hand) }) && !KemsRules.isKems(g.players[g.human].hand) {
                                fail("adversar cu Kems nestrigat")
                            }
                            if !g.isLegal(KemsBot.choose(for: g.current, engine: g, mistakes: false), for: g.current) { fail("sfat nepermis") }
                        }
                        return g.phase == .gameOver
                    }
                    games += 1; rounds += e.history.count
                    draws += e.history.filter { $0.winner == nil }.count
                    if !done { fail("partidă neterminată: \(players)p") }
                    for h in e.history {
                        if let w = h.winner, !KemsRules.isKems(h.hands[w]) { fail("câștigător fără patru la fel") }
                    }
                }
            }
        }
        return errors.isEmpty ? "KEMS OK: \(games) partide, \(rounds) runde (\(draws) fără câștigător), \(steps) mutări"
                              : "KEMS FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func septicaStress() -> String {
        var games = 0, hands = 0, steps = 0, draws = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for diff in MacaoDifficulty.allCases {
                for k in 0..<10 {
                    let target = [1, 3, 5][k % 3]
                    let e = SepticaEngine(settings: SepticaSettings(players: players, targetWins: target, difficulty: diff))
                    let total = SepticaRules.deck(players: players).count
                    let done = e.fastForward(maxSteps: 400_000) { g in
                        steps += 1
                        if g.phase == .playing {
                            let sizes = Set(g.players.map(\.hand.count))
                            if g.trick.isEmpty && sizes.count != 1 { fail("mâini inegale la începutul levatei") }
                            if g.stage != .collect && g.players[g.current].hand.isEmpty { fail("la rând e cineva fără cărți") }
                            if g.stage != .collect && !g.isLegal(SepticaBot.choose(for: g.current, engine: g, mistakes: false), for: g.current) { fail("sfat nepermis") }
                            if g.players.reduce(0, { $0 + $1.hand.count }) + g.stock.count + g.trick.count > total { fail("prea multe cărți") }
                        } else if let last = g.history.last, last.points.reduce(0, +) != 8 {
                            fail("\(last.points.reduce(0, +)) puncte într-o rundă în loc de 8")
                        }
                        return g.phase == .gameOver
                    }
                    games += 1; hands += e.history.count
                    draws += e.history.filter { $0.winner == nil }.count
                    if !done { fail("partidă neterminată: \(players)p") }
                }
            }
        }
        return errors.isEmpty ? "SEPTICA OK: \(games) partide, \(hands) runde (\(draws) egale), \(steps) pași"
                              : "SEPTICA FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    /// Țintar: roboți de niveluri diferite joacă între ei; fiecare partidă trebuie să se termine cu reguli respectate.
    private static func tintarStress() -> String {
        var games = 0, plies = 0, draws = 0, hardWins = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        var rng = WallRandom(seed: 24)
        // (nivelul albului, nivelul roșului, câte partide)
        for (a, b, count) in [(0, 0, 20), (1, 0, 10), (1, 1, 10), (2, 0, 2)] {
            for _ in 0..<count {
                var s = TintarState()
                var n = 0
                while s.outcome == .ongoing, n < 3000 {
                    let legal = s.legal()
                    guard let m = TintarBot.choose(s, level: s.turn == 0 ? a : b, using: &rng), legal.contains(m) else {
                        fail("mutare greșită la \(a)-\(b), tura \(s.plies)"); break
                    }
                    s.apply(m)
                    n += 1
                    for p in 0...1 where s.hand[p] < 0 || s.total(p) > 9 { fail("număr greșit de piese: jucătorul \(p)") }
                    if s.board.contains(where: { $0 < -1 || $0 > 1 }) { fail("tablă stricată") }
                }
                games += 1; plies += s.plies
                switch s.outcome {
                case .ongoing: fail("partidă neterminată la \(a)-\(b) după \(n) mutări")
                case .draw: draws += 1
                case .win(let w):
                    if a == 2, w == 0 { hardWins += 1 }
                    if s.hand[1 - w] == 0, s.count(1 - w) >= 3, !s.legal().isEmpty { fail("câștigător fără motiv") }
                }
            }
        }
        return errors.isEmpty ? "TINTAR OK: \(games) partide, \(plies) ture, \(draws) remize, nivelul greu a câștigat \(hardWins) din 2"
                              : "TINTAR FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    /// X și 0: robotul de la fiecare nivel joacă împotriva unor mutări la întâmplare; cel greu nu are voie să piardă.
    /// Fotbal pe hârtie: roboții joacă între ei și cu un jucător la întâmplare; fiecare mutare trebuie să fie
    /// permisă, nicio linie nu se trage de două ori și fiecare partidă se termină.
    private static func paperStress() -> String {
        var games = 0, goals = 0, stuck = 0, hardWins = 0, hardGames = 0, longest = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        var rng = WallRandom(seed: 1986)
        // terenul: din centru sunt opt mutări, din colț una singură, iar în poartă se intră doar din gura porții
        if PaperState().moves.count != 8 { fail("din centru nu sunt 8 mutări") }
        var corner = PaperState(); corner.ball = PaperField.node(0, 0)
        if corner.moves.count != 1 { fail("din colț sunt \(corner.moves.count) mutări") }
        var mouth = PaperState(); mouth.ball = PaperField.node(PaperField.w / 2, 0)
        if mouth.moves.filter({ PaperField.scorer(PaperField.neighbor[mouth.ball][$0]) == 0 }).count != 3 { fail("gura porții nu are 3 intrări") }
        var post = PaperState(); post.ball = PaperField.node(PaperField.goalMin, 0)
        if post.moves.filter({ PaperField.scorer(PaperField.neighbor[post.ball][$0]) == 0 }).count != 1 { fail("de la stâlp nu e o singură intrare") }
        for (a, b) in [(2, 0), (0, 2), (2, 1), (1, 2), (1, 1), (2, 2), (0, 0), (1, 0)] {
            for g in 0..<6 {
                var s = PaperState()
                s.turn = g % 2
                var segments = 0
                var seen = Set<Int>()
                play: while s.winner == nil {
                    let level = s.turn == 0 ? a : b
                    let mover = s.turn
                    let plan = PaperBot.plan(s, level: level, using: &rng)
                    if plan.isEmpty { fail("plan gol: nivelul \(level)"); break }
                    for d in plan {
                        guard s.winner == nil, s.turn == mover else { fail("plan prea lung: nivelul \(level)"); break play }
                        guard s.canPlay(d) else { fail("mutare nepermisă: nivelul \(level)"); break play }
                        let from = s.ball, to = PaperField.neighbor[from][d]
                        let key = min(from, to) * 1000 + max(from, to)
                        if !seen.insert(key).inserted { fail("linie trasă de două ori") ; break play }
                        s.play(d)
                        segments += 1
                    }
                    if segments > 400 { fail("partidă fără sfârșit: \(a) – \(b)"); break }
                }
                games += 1
                longest = max(longest, segments)
                guard let w = s.winner else { continue }
                if s.byGoal {
                    goals += 1
                    if PaperField.scorer(s.ball) != w { fail("gol dat celui greșit") }
                } else {
                    stuck += 1
                    if !s.moves.isEmpty && s.winner == nil { fail("blocaj fals") }
                }
                if (a == 2 && b == 0) || (a == 0 && b == 2) {
                    hardGames += 1
                    if w == (a == 2 ? 0 : 1) { hardWins += 1 }
                }
            }
        }
        if hardWins * 2 < hardGames { fail("robotul greu a câștigat doar \(hardWins) din \(hardGames) cu cel ușor") }
        return errors.isEmpty
            ? "FOTBAL PE HARTIE OK: \(games) partide, \(goals) goluri, \(stuck) blocaje, greu–ușor \(hardWins)/\(hardGames), cea mai lungă \(longest) linii"
            : "FOTBAL PE HARTIE FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    /// Dracula: drumul complet trebuie să ducă la final, iar atingerile la întâmplare nu au voie să strice starea.
    private static func draculaStress() -> String {
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        var walk = DRGame()
        if !walk.playThrough() { fail("drumul complet nu ajunge la final: \(walk.hint)") }
        for spot in DRSpot.allCases where DRScene.rect(of: spot).isEmpty { fail("loc fără dreptunghi: \(spot.rawValue)") }

        var rng = WallRandom(seed: 1377)
        var runs = 0, finished = 0, taps = 0
        for _ in 0..<300 {
            var g = DRGame()
            var n = 0
            while !g.finished, n < 4000 {
                n += 1
                guard let spot = g.spots.randomElement(using: &rng) else { fail("cameră fără locuri: \(g.state.room.rawValue)"); break }
                let before = g.state.room
                let out = g.tap(spot)
                taps += 1
                if out.text.isEmpty { fail("fără text: \(spot.rawValue)") }
                if g.state.room != before, DRGame.destination(of: spot) == nil, spot != .fireplace { fail("mutare neașteptată: \(spot.rawValue)") }
                if out.puzzle == .code {
                    if g.tryCode([1, 2, 3, 4]) != nil { fail("sertarul s-a deschis cu un cod greșit") }
                    if Int.random(in: 0..<3, using: &rng) == 0, g.tryCode(DRGame.code) == nil { fail("codul bun nu deschide sertarul") }
                }
                if out.puzzle == .emblems {
                    for _ in 0..<Int.random(in: 1...6, using: &rng) { _ = g.rotate(Int.random(in: 0..<3, using: &rng)) }
                }
                if Set(g.state.items).count != g.state.items.count { fail("obiect dublat după \(spot.rawValue)") }
                if g.state.discs.count != 3 || g.state.discs.contains(where: { $0 < 0 || $0 >= DRGame.symbols }) { fail("peceți stricate") }
                if g.state.room == .stair, !g.flag(.fireplaceOpen) { fail("pe scară fără șemineul deschis") }
                if g.state.room != .courtyard, g.state.room != .guardRoom, !g.flag(.lanternLit) { fail("în întuneric fără felinar") }
            }
            runs += 1
            if g.finished { finished += 1 }
        }
        if finished == 0 { fail("nicio partidă la întâmplare nu s-a terminat") }
        return errors.isEmpty ? "DRACULA OK: drum complet, \(runs) partide la întâmplare, \(finished) terminate, \(taps) atingeri"
                              : "DRACULA FAIL\n" + errors.joined(separator: "\n")
    }

    private static func xoStress() -> String {
        var games = 0, botWins = 0, draws = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        var rng = WallRandom(seed: 2026)
        for level in 0...2 {
            for g in 0..<300 {
                var b = [XOMark?](repeating: nil, count: 9)
                var turn: XOMark = g % 2 == 0 ? .x : .o
                var n = 0
                while !XORules.isOver(b) {
                    let m = turn == .o ? XOBot.move(b, as: .o, level: level, using: &rng)
                                       : XORules.empty(b).randomElement(using: &rng)
                    guard let m, b[m] == nil else { fail("mutare greșită: nivelul \(level)"); break }
                    b[m] = turn
                    turn = turn.other
                    n += 1
                    if n > 9 { fail("prea multe mutări: nivelul \(level)"); break }
                }
                games += 1
                let w = XORules.winner(b)?.mark
                if w == .o { botWins += 1 } else if w == nil { draws += 1 }
                if level == 2, w == .x { fail("robotul greu a pierdut o rundă") }
            }
        }
        return errors.isEmpty ? "X SI 0 OK: \(games) runde, \(botWins) câștigate de robot, \(draws) remize"
                              : "X SI 0 FAIL: \(games) runde\n" + errors.joined(separator: "\n")
    }

    /// Sparge zidul: datele tuturor meciurilor trebuie să fie întregi, iar un robot care trage la întâmplare
    /// trebuie să poată termina fiecare salvă și fiecare partidă.
    private static func wallStress() -> String {
        var games = 0, won = 0, shots = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }

        let all = WallMatches.all
        if all.count != WallMatchData.count { fail("meciuri citite: \(all.count) din \(WallMatchData.count)") }
        if WallMatches.byEdition.contains(where: { $0.isEmpty }) { fail("ediție fără meciuri") }
        for m in all {
            let final = m.score(atMinute: 200)
            if final.home != m.homeGoals || final.away != m.awayGoals { fail("golurile nu dau scorul: \(m.key)") }
            if m.goals.contains(where: { $0.minute > m.duration }), m.extra == 0 { fail("gol după minutul 90 fără prelungiri: \(m.key)") }
            if m.hasShootout, m.homePens == m.awayPens { fail("departajare fără câștigător: \(m.key)") }
            if WallText.team(m.home).isEmpty || WallText.team(m.away).isEmpty { fail("echipă fără nume: \(m.key)") }
        }

        // câte un meci de grupă și finala din cinci ediții
        var picks: [WallMatch] = []
        for e in [0, 6, 12, 18, WallEdition.all.count - 1] where e < WallMatches.byEdition.count {
            let list = WallMatches.byEdition[e]
            if let first = list.first { picks.append(first) }
            if let last = list.last { picks.append(last) }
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
        return errors.isEmpty ? "ZIDUL OK: \(all.count) meciuri verificate, \(games) partide, \(won) câștigate, \(shots) salve"
                              : "ZIDUL FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func razboiStress() -> String {
        var games = 0, steps = 0, wars = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for limit in [50, 100, 0] {
                for _ in 0..<10 {
                    let e = RazboiEngine(settings: RazboiSettings(players: players, limit: limit))
                    let total = e.cardsInPlay
                    let done = e.fastForward(maxSteps: 400_000) { g in
                        steps += 1
                        if g.cardsInPlay != total { fail("\(g.cardsInPlay) cărți în joc în loc de \(total)") }
                        return g.phase == .gameOver
                    }
                    games += 1; wars += e.wars
                    if !done || e.winner == nil { fail("partidă neterminată: \(players)p, limită \(limit)") }
                }
            }
        }
        return errors.isEmpty ? "RAZBOI OK: \(games) partide, \(wars) războaie, \(steps) pași"
                              : "RAZBOI FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func pacaliciStress() -> String {
        var games = 0, steps = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for _ in 0..<60 {
                let e = PacaliciEngine(players: players)
                let done = e.fastForward(maxSteps: 50_000) { g in
                    steps += 1
                    if g.cardsInPlay != 53 { fail("\(g.cardsInPlay) cărți în joc în loc de 53") }
                    if g.phase == .playing && g.players[g.current].hand.isEmpty { fail("la rând e cineva fără cărți") }
                    return g.phase == .gameOver
                }
                games += 1
                if !done { fail("partidă neterminată: \(players)p") }
                if e.loser == nil { fail("nimeni n-a rămas cu Păcălici") }
                if let l = e.loser, e.players[l].hand.count != 1 { fail("Păcălici cu \(e.players[l].hand.count) cărți") }
            }
        }
        return errors.isEmpty ? "PACALICI OK: \(games) partide, \(steps) trageri"
                              : "PACALICI FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func cruceStress() -> String {
        var games = 0, hands = 0, steps = 0, failed = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for diff in MacaoDifficulty.allCases {
            for k in 0..<20 {
                let e = CruceEngine(settings: CruceSettings(target: [11, 15, 21][k % 3], difficulty: diff))
                let done = e.fastForward(maxSteps: 400_000) { g in
                    steps += 1
                    if g.phase == .playing && g.stage == .play {
                        let legal = g.legal(for: g.current)
                        if legal.isEmpty { fail("nicio carte permisă") }
                        if !legal.contains(CruceBot.choose(for: g.current, engine: g, mistakes: false)) { fail("sfat nepermis") }
                        if g.trick.isEmpty && Set(g.players.map(\.hand.count)).count != 1 { fail("mâini inegale") }
                    }
                    return g.phase == .gameOver
                }
                games += 1; hands += e.history.count
                failed += e.history.filter { $0.game[e.team(of: $0.bidder)] < 0 }.count
                if !done { fail("partidă neterminată") }
                for h in e.history where h.points[0] + h.points[1] < 120 { fail("\(h.points[0] + h.points[1]) puncte într-o rundă") }
            }
        }
        return errors.isEmpty ? "CRUCE OK: \(games) partide, \(hands) runde (\(failed) licitații căzute), \(steps) pași"
                              : "CRUCE FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func tabinetStress() -> String {
        var games = 0, hands = 0, steps = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for players in 2...4 {
            for diff in MacaoDifficulty.allCases {
                for k in 0..<4 {
                    let e = TabinetEngine(settings: TabinetSettings(players: players, target: [31, 51, 101][k % 3], difficulty: diff))
                    let done = e.fastForward(maxSteps: 400_000) { g in
                        steps += 1
                        if g.phase == .playing {
                            if g.cardsInPlay != 52 { fail("\(g.cardsInPlay) cărți în joc în loc de 52") }
                            if g.players[g.current].hand.isEmpty { fail("la rând e cineva fără cărți") }
                            if !g.isLegal(TabinetBot.choose(for: g.current, engine: g, mistakes: false), for: g.current) { fail("sfat nepermis") }
                        } else if !g.results.isEmpty {
                            let r = g.results
                            if r.reduce(0, { $0 + $1.cardPoints }) != 22 { fail("\(r.reduce(0, { $0 + $1.cardPoints })) puncte din cărți în loc de 22") }
                            if r.reduce(0, { $0 + $1.cards }) != 52 { fail("cărți luate: \(r.reduce(0, { $0 + $1.cards }))") }
                        }
                        return g.phase == .gameOver
                    }
                    games += 1; hands += e.round + 1
                    if !done { fail("partidă neterminată: \(players)p") }
                }
            }
        }
        return errors.isEmpty ? "TABINET OK: \(games) partide, \(hands) runde, \(steps) mutări"
                              : "TABINET FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func s66Stress() -> String {
        var games = 0, hands = 0, steps = 0
        var errors: [String] = []
        func fail(_ s: String) { if errors.count < 20 { errors.append(s) } }
        for diff in MacaoDifficulty.allCases {
            for k in 0..<30 {
                let e = S66Engine(settings: S66Settings(target: [3, 5, 7][k % 3], difficulty: diff))
                let done = e.fastForward(maxSteps: 200_000) { g in
                    steps += 1
                    if g.phase == .playing {
                        if g.hands[0].count + g.hands[1].count + g.stock.count + g.trick.count > 24 { fail("prea multe cărți") }
                        if g.stage == .play {
                            let legal = g.legal(for: g.current)
                            if legal.isEmpty { fail("nicio carte permisă") }
                            if !legal.contains(S66Bot.choose(for: g.current, engine: g, mistakes: false)) { fail("sfat nepermis") }
                            if g.trick.isEmpty && g.hands[0].count != g.hands[1].count { fail("mâini inegale") }
                        }
                    }
                    return g.phase == .gameOver
                }
                games += 1; hands += e.history.count
                if !done { fail("partidă neterminată") }
                if e.history.contains(where: { !(1...3).contains($0.gamePoints) }) { fail("puncte de joc greșite") }
            }
        }
        return errors.isEmpty ? "66 OK: \(games) partide, \(hands) runde, \(steps) pași"
                              : "66 FAIL: \(games) partide\n" + errors.joined(separator: "\n")
    }

    private static func remiStress() -> String {
        var hands = 0, turns = 0
        var errors: [String] = []
        for players in 2...4 {
            let names = Array(["Tu", "A", "B", "C"].prefix(players))
            for _ in 0..<40 {
                var s = RemiState.newHand(names: names, humanIndex: 0, starter: Int.random(in: 0..<players))
                var t = 0
                while s.phase != .handOver && t < 2000 {
                    RemiBot.playTurn(&s)
                    t += 1
                }
                turns += t
                hands += 1
                if s.phase != .handOver && errors.count < 20 { errors.append("mână neterminată (\(players)p)") }
            }
        }
        return errors.isEmpty ? "REMI OK: \(hands) mâini, \(turns) ture"
                              : "REMI FAIL: \(hands) mâini\n" + errors.joined(separator: "\n")
    }
}

/// Ecranele Remi pentru capturi (păstrează motorul pe durata ecranului).
private struct RemiShotScreen: View {
    @StateObject private var engine: RemiEngine
    init(shot: Int) { _engine = StateObject(wrappedValue: RemiShots.engine(for: shot)) }
    var body: some View { RemiGameView(engine: engine) }
}

/// Ecranele Avioane pentru capturi: modelul pornește direct pe scena cerută.
private struct AvioaneShotScreen: View {
    init(scene: String) { GameViewModel.forcedScene = scene }
    var body: some View { AvioaneRootView() }
}
