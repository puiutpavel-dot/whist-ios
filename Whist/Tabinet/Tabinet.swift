import Foundation
import SwiftUI

/// Tabinet — iei de pe masă cărțile care fac, adunate, cât cartea ta.
///
/// Valori: 2–10 cât scrie pe ele, valet 12, damă 13, popă 14, as 1 sau 11. Dacă iei tot de pe masă
/// e „tablă” (un punct). Puncte la sfârșit: fiecare as, popă, damă, valet și zece — 1; zece de caro — încă 1;
/// doi de treflă — 1; cele mai multe cărți — 3.
enum TabinetRules {
    /// Valoarea unei cărți aflate pe masă.
    static func value(_ c: Card) -> Int {
        switch c.rank {
        case 14: return 1
        case 11: return 12
        case 12: return 13
        case 13: return 14
        default: return c.rank
        }
    }

    /// Cât poate „valora” cartea jucată din mână: asul ia și 1, și 11.
    static func handValues(_ c: Card) -> [Int] { c.rank == 14 ? [1, 11] : [value(c)] }

    static func cardPoints(_ c: Card) -> Int {
        var p = c.rank >= 10 ? 1 : 0
        if c.rank == 10 && c.suit == .diamonds { p += 1 }
        if c.rank == 2 && c.suit == .clubs { p += 1 }
        return p
    }

    static func handSize(players n: Int) -> Int { n == 3 ? 4 : 6 }

    /// Se pot împărți cărțile în grupuri care fac fiecare `target`?
    static func splits(_ cards: [Card], into target: Int) -> Bool {
        let vals = cards.map(value).sorted(by: >)
        guard !vals.isEmpty, vals.reduce(0, +) % target == 0, vals[0] <= target else { return false }
        var used = [Bool](repeating: false, count: vals.count)
        func fill(_ remaining: Int, _ from: Int, _ left: Int) -> Bool {
            if left == 0 { return true }
            if remaining == 0 {
                return fill(target, 0, left)
            }
            for i in from..<vals.count where !used[i] && vals[i] <= remaining {
                used[i] = true
                if fill(remaining - vals[i], i + 1, left - 1) { return true }
                used[i] = false
                // primul loc liber dintr-un grup nou trebuie ocupat: altă încercare ar repeta aceeași împărțire
                if remaining == target { return false }
            }
            return false
        }
        return fill(target, 0, vals.count)
    }

    static func canCapture(_ card: Card, _ set: [Card]) -> Bool {
        !set.isEmpty && handValues(card).contains { splits(set, into: $0) }
    }
}

enum TabinetMove: Equatable {
    case capture(Card, [Card])
    case lay(Card)
}

struct TabinetSettings {
    var players = 2
    var target = 51
    var difficulty: MacaoDifficulty = .medium
    var speed = 1.0
}

struct TabinetPlayer: Identifiable {
    let id: Int
    var name: String
    var isHuman: Bool
    var hand: [Card] = []
}

struct TabinetResult: Equatable {
    var cards = 0
    var cardPoints = 0
    var tables = 0
    var most = 0
    var total: Int { cardPoints + tables + most }
}

@MainActor
final class TabinetEngine: ObservableObject {
    enum Phase: Equatable { case playing, handEnd, gameOver }

    @Published private(set) var players: [TabinetPlayer]
    @Published private(set) var phase: Phase = .playing
    @Published private(set) var current = 0
    @Published private(set) var table: [Card] = []
    @Published private(set) var stock: [Card] = []
    @Published private(set) var captured: [[Card]] = []
    @Published private(set) var tables: [Int] = []
    @Published private(set) var scores: [Int] = []
    @Published private(set) var round = 0
    @Published private(set) var lastEvent: String? = nil
    @Published private(set) var results: [TabinetResult] = []

    let human = 0
    let settings: TabinetSettings
    var frozen = false
    private var botTask: Task<Void, Never>?
    private var starter: Int
    private var lastCapturer: Int? = nil

    static let botNames = ["Ana", "Mihai", "Ioana"]

    init(settings: TabinetSettings = TabinetSettings()) {
        self.settings = settings
        var list = [TabinetPlayer(id: 0, name: L("name.you"), isHuman: true)]
        for i in 1..<max(2, min(4, settings.players)) {
            list.append(TabinetPlayer(id: i, name: Self.botNames[i - 1], isHuman: false))
        }
        players = list
        starter = Int.random(in: 0..<list.count)
        scores = Array(repeating: 0, count: list.count == 4 ? 2 : list.count)
        startHand()
    }

    var n: Int { players.count }
    var teamCount: Int { n == 4 ? 2 : n }
    func team(of p: Int) -> Int { n == 4 ? p % 2 : p }
    var winnerTeam: Int { scores.indices.max { scores[$0] < scores[$1] } ?? 0 }
    var cardsInPlay: Int { table.count + stock.count + captured.reduce(0) { $0 + $1.count } + players.reduce(0) { $0 + $1.hand.count } }

    private func startHand() {
        var d = Suit.allCases.flatMap { s in (2...14).map { Card(suit: s, rank: $0) } }.shuffled()
        table = Array(d.suffix(4))
        d.removeLast(4)
        stock = d
        captured = Array(repeating: [], count: teamCount)
        tables = Array(repeating: 0, count: teamCount)
        lastCapturer = nil
        results = []
        lastEvent = nil
        deal()
        current = starter
        phase = .playing
        runBots()
    }

    private func deal() {
        let size = TabinetRules.handSize(players: n)
        for i in players.indices {
            players[i].hand = Self.sortHand(Array(stock.suffix(size)))
            stock.removeLast(min(size, stock.count))
        }
    }

    static func sortHand(_ h: [Card]) -> [Card] {
        h.sorted { (TabinetRules.value($0), $0.suit.rawValue) < (TabinetRules.value($1), $1.suit.rawValue) }
    }

    func isLegal(_ m: TabinetMove, for p: Int) -> Bool {
        guard phase == .playing, p == current else { return false }
        switch m {
        case .lay(let c): return players[p].hand.contains(c)
        case .capture(let c, let set):
            return players[p].hand.contains(c) && Set(set).count == set.count
                && set.allSatisfy { table.contains($0) } && TabinetRules.canCapture(c, set)
        }
    }

    func humanMove(_ m: TabinetMove) {
        guard current == human, isLegal(m, for: human) else { return }
        Haptics.tap()
        apply(m, by: human)
        runBots()
    }

    func nextHand() {
        guard phase == .handEnd else { return }
        round += 1
        starter = (starter + 1) % n
        startHand()
    }

    func stop() { botTask?.cancel() }

    private func apply(_ m: TabinetMove, by p: Int) {
        guard isLegal(m, for: p) else { return }
        let t = team(of: p)
        let name = players[p].name
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            switch m {
            case .lay(let c):
                players[p].hand.removeAll { $0 == c }
                table.append(c)
                lastEvent = L("t.event.lay", name, c.label)
            case .capture(let c, let set):
                players[p].hand.removeAll { $0 == c }
                table.removeAll { set.contains($0) }
                captured[t] += set + [c]
                lastCapturer = t
                if table.isEmpty {
                    tables[t] += 1
                    lastEvent = L("t.event.table", name)
                    if p == human && !frozen { Haptics.success() }
                } else {
                    lastEvent = L("t.event.capture", name, c.label, set.map(\.label).joined(separator: " "))
                }
            }
        }
        current = (p + 1) % n
        guard players.allSatisfy(\.hand.isEmpty) else { return }
        if stock.isEmpty {
            endHand()
        } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { deal() }
        }
    }

    private func endHand() {
        // ce a rămas pe masă merge la cine a luat ultimul
        captured[lastCapturer ?? team(of: starter)] += table
        table = []
        var res = (0..<teamCount).map { t in
            TabinetResult(cards: captured[t].count, cardPoints: captured[t].reduce(0) { $0 + TabinetRules.cardPoints($1) }, tables: tables[t])
        }
        let top = res.map(\.cards).max() ?? 0
        let leaders = res.indices.filter { res[$0].cards == top }
        if leaders.count == 1 { res[leaders[0]].most = 3 }
        results = res
        for t in 0..<teamCount { scores[t] += res[t].total }
        let best = scores.max() ?? 0
        let done = best >= settings.target && scores.filter { $0 == best }.count == 1 || round >= 60
        if done && winnerTeam == team(of: human) && !frozen { Haptics.success() }
        phase = done ? .gameOver : .handEnd
    }

    @discardableResult
    func fastForward(maxSteps: Int = 200_000, until stop: (TabinetEngine) -> Bool) -> Bool {
        botTask?.cancel()
        frozen = true
        for _ in 0..<maxSteps {
            if stop(self) { return true }
            switch phase {
            case .playing: apply(TabinetBot.choose(for: current, engine: self, mistakes: true), by: current)
            case .handEnd: nextHand()
            case .gameOver: return stop(self)
            }
        }
        return stop(self)
    }

    private func runBots() {
        botTask?.cancel()
        guard !frozen else { return }
        botTask = Task { [weak self] in await self?.botLoop() }
    }

    private func botLoop() async {
        while !Task.isCancelled {
            guard phase == .playing, current != human else { return }
            try? await Task.sleep(nanoseconds: UInt64(1.2 / max(settings.speed, 0.25) * 1_000_000_000))
            if Task.isCancelled { return }
            let p = current
            guard phase == .playing, p != human else { return }
            apply(TabinetBot.choose(for: p, engine: self, mistakes: true), by: p)
        }
    }
}

@MainActor
enum TabinetBot {
    /// Cea mai bună luare cu o carte anume: mulțimea de cărți de pe masă care aduce cel mai mult.
    static func bestCapture(with card: Card, table: [Card]) -> (set: [Card], gain: Int)? {
        // la mese foarte pline mă uit doar la primele 12 cărți
        let pool = Array(table.prefix(12))
        var best: (set: [Card], gain: Int)? = nil
        let vals = pool.map(TabinetRules.value)
        let targets = TabinetRules.handValues(card)
        for mask in 1..<(1 << pool.count) {
            // întâi suma: cele mai multe combinații cad aici, fără altă muncă
            var sum = 0
            for i in pool.indices where mask & (1 << i) != 0 { sum += vals[i] }
            guard targets.contains(where: { sum % $0 == 0 }) else { continue }
            var set: [Card] = []
            for i in pool.indices where mask & (1 << i) != 0 { set.append(pool[i]) }
            guard TabinetRules.canCapture(card, set) else { continue }
            var gain = set.count * 2 + set.reduce(0) { $0 + TabinetRules.cardPoints($1) } * 10 + TabinetRules.cardPoints(card) * 10
            if set.count == table.count { gain += 12 }
            if best == nil || gain > best!.gain { best = (set, gain) }
        }
        return best
    }

    static func choose(for p: Int, engine e: TabinetEngine, mistakes: Bool) -> TabinetMove {
        let hand = e.players[p].hand
        guard let first = hand.first else { return .lay(Card(suit: .spades, rank: 2)) }
        let slip = mistakes && Double.random(in: 0..<1) < e.settings.difficulty.mistakeRate * 0.6
        if !slip {
            var best: (move: TabinetMove, gain: Int)? = nil
            for c in hand {
                if let cap = bestCapture(with: c, table: e.table), best == nil || cap.gain > best!.gain {
                    best = (.capture(c, cap.set), cap.gain)
                }
            }
            if let b = best { return b.move }
        }
        // nimic de luat: las jos cartea cea mai puțin valoroasă, de preferat una din care mai am
        let lay = hand.min { a, b in
            let ka = (TabinetRules.cardPoints(a), -hand.filter { TabinetRules.value($0) == TabinetRules.value(a) }.count, TabinetRules.value(a), a.suit.rawValue)
            let kb = (TabinetRules.cardPoints(b), -hand.filter { TabinetRules.value($0) == TabinetRules.value(b) }.count, TabinetRules.value(b), b.suit.rawValue)
            return ka < kb
        }
        return .lay(lay ?? first)
    }
}

// MARK: - Ecrane

extension Theme {
    static let tabinet = Color(hex: 0x0EA5A4)
    static let tabinetGradient = [Color(hex: 0x0D7C8C), Color(hex: 0x0B3F56), Color(hex: 0x051722)]
}

struct TabinetArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        HStack(spacing: -cardWidth * 0.3) {
            CardView(card: Card(suit: .clubs, rank: 2), width: cardWidth).rotationEffect(.degrees(-12))
            CardView(card: Card(suit: .diamonds, rank: 10), width: cardWidth)
            CardView(card: Card(suit: .spades, rank: 14), width: cardWidth).rotationEffect(.degrees(12))
        }
    }
}

struct TabinetMenuView: View {
    @AppStorage("tabinet.players") private var playerCount = 2
    @AppStorage("tabinet.target") private var target = 51
    @AppStorage("tabinet.difficulty") private var difficulty = 1
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("tabinet.games") private var gamesPlayed = 0
    @AppStorage("tabinet.wins") private var gamesWon = 0
    @AppStorage("tabinet.best") private var bestScore = 0
    @State private var playing = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("t.title"), tagline: L("t.menu.tagline"), gradient: Theme.tabinetGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(bestScore)", L("k.stat.best"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { TabinetArt(cardWidth: 60) }) {
            MenuLabel(L("w.menu.players"))
            Pills(options: [2, 3, 4], selection: $playerCount) { "\($0)" }
            Text(L(playerCount == 4 ? "t.menu.team" : "t.menu.solo")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
            Divider().overlay(Theme.line)
            MenuLabel(L("k.menu.target"))
            Pills(options: [31, 51, 101], selection: $target) { "\($0)" }
            Divider().overlay(Theme.line)
            MenuLabel(L("c.menu.difficulty"))
            Pills(options: [0, 1, 2], selection: $difficulty) { MacaoDifficulty(rawValue: $0)?.title ?? "" }
            Divider().overlay(Theme.line)
            MenuLabel(L("w.menu.speed"))
            Pills(options: [0.6, 1.0, 1.8], selection: $speed) {
                $0 < 0.9 ? L("w.speed.slow") : ($0 < 1.5 ? L("w.speed.normal") : L("w.speed.fast"))
            }
        }
        .fullScreenCover(isPresented: $playing) {
            TabinetGameView(settings: TabinetSettings(players: playerCount, target: target,
                                                      difficulty: MacaoDifficulty(rawValue: difficulty) ?? .medium, speed: speed)) { won, score in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                bestScore = max(bestScore, score)
            }
        }
        .sheet(isPresented: $showRules) { TabinetRulesView() }
    }
}

struct TabinetRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("t.r.title"), color: Theme.tabinet, rules: [
            ("flag.checkered", L("t.r.goal.t"), L("t.r.goal.x")),
            ("rectangle.on.rectangle", L("t.r.cards.t"), L("t.r.cards.x")),
            ("hand.point.up.left.fill", L("t.r.turn.t"), L("t.r.turn.x")),
            ("sparkles", L("t.r.table.t"), L("t.r.table.x")),
            ("sum", L("t.r.score.t"), L("t.r.score.x")),
        ])
    }
}

struct TabinetGameView: View {
    @StateObject private var engine: TabinetEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var card: Card? = nil
    @State private var picked: [Card] = []
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: TabinetSettings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: TabinetEngine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: TabinetEngine, card: Card? = nil, picked: [Card] = []) {
        _engine = StateObject(wrappedValue: engine)
        _card = State(initialValue: card)
        _picked = State(initialValue: picked)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    private var myTurn: Bool { engine.phase == .playing && engine.current == engine.human }
    private var myTeam: Int { engine.team(of: engine.human) }
    private func teamName(_ t: Int) -> String {
        if engine.n == 4 { return L(t == myTeam ? "k.team.us" : "k.team.them") }
        return engine.players[t].name
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            GeometryReader { geo in
                let compact = geo.size.height < 720
                VStack(spacing: compact ? 8 : 10) {
                    SimpleTopBar(title: L("c.round", engine.round + 1), subtitle: L("k.target", engine.settings.target),
                                 onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                                 onRules: { showRules = true })
                    HStack(spacing: 6) {
                        ForEach(engine.players.dropFirst()) { p in
                            let t = engine.team(of: p.id)
                            SimpleOpponentTile(name: p.name, index: p.id,
                                               line1: L("t.taken", engine.captured[t].count, engine.tables[t]),
                                               line2: L("s.points", engine.scores[t]),
                                               active: engine.current == p.id && engine.phase == .playing,
                                               tag: engine.n == 4 && t == myTeam ? L("k.partner") : nil)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    tableView(compact: compact)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(TableFelt())
                    VStack(spacing: 2) {
                        let p = engine.players[engine.current]
                        Text(p.isHuman ? L("w.turn.you") : L("w.turn.playing", p.name))
                            .font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(detailLine).font(Theme.font(13, .semibold)).foregroundStyle(myTurn ? Theme.gold : Theme.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Text(L("t.mine", engine.captured[myTeam].count, engine.tables[myTeam], engine.scores[myTeam]))
                            .font(Theme.font(12, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    HStack(spacing: 8) {
                        let canTake = myTurn && card.map { engine.isLegal(.capture($0, picked), for: engine.human) } ?? false
                        SimplePill(title: L("t.act.take"), icon: "hand.point.up.left.fill", enabled: canTake) {
                            guard let c = card else { return }
                            let set = picked
                            clear()
                            engine.humanMove(.capture(c, set))
                        }
                        SimplePill(title: L("t.act.lay"), icon: "arrow.up.to.line", primary: false, enabled: myTurn && card != nil && picked.isEmpty) {
                            guard let c = card else { return }
                            clear()
                            engine.humanMove(.lay(c))
                        }
                    }
                    .opacity(myTurn ? 1 : 0)
                    PlayableHand(cards: engine.players[engine.human].hand, playable: Set(card.map { [$0] } ?? []), active: myTurn && card != nil) { c in
                        guard myTurn else { return }
                        card = card == c ? nil : c
                        Haptics.tap()
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
            if engine.phase != .playing {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                summary.padding(20).transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { TabinetRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.current) { _, _ in clear() }
        .onChange(of: engine.phase) { _, p in
            clear()
            guard p == .gameOver, !reported else { return }
            reported = true
            onFinish(engine.winnerTeam == myTeam, engine.scores[myTeam])
        }
        .onDisappear { engine.stop() }
    }

    private func clear() {
        card = nil
        picked = []
    }

    private func tableView(compact: Bool) -> some View {
        let w: CGFloat = engine.table.count > 10 ? 44 : (compact ? 52 : 60)
        return VStack(spacing: 8) {
            Text(L("x.stock", engine.stock.count)).font(Theme.font(11, .bold)).foregroundStyle(Theme.muted)
            if engine.table.isEmpty {
                Text(L("t.emptyTable")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted.opacity(0.8)).frame(maxHeight: .infinity)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: w), spacing: 8)], spacing: 8) {
                    ForEach(engine.table) { c in
                        let on = picked.contains(c)
                        CardView(card: c, width: w, glow: on)
                            .onTapGesture {
                                guard myTurn else { return }
                                if let i = picked.firstIndex(of: c) { picked.remove(at: i) } else { picked.append(c) }
                                Haptics.tap()
                            }
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 12)
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.vertical, 10)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: picked)
    }

    private var detailLine: String {
        guard myTurn else { return engine.lastEvent ?? "" }
        if let c = card, !picked.isEmpty, !engine.isLegal(.capture(c, picked), for: engine.human) {
            return L("t.hint.sum", picked.reduce(0) { $0 + TabinetRules.value($1) }, TabinetRules.handValues(c).map { "\($0)" }.joined(separator: " / "))
        }
        switch TabinetBot.choose(for: engine.human, engine: engine, mistakes: false) {
        case .lay(let c): return L("c.tip", L("t.tip.lay", c.label))
        case .capture(let c, let set): return L("c.tip", L("t.tip.take", c.label, set.map(\.label).joined(separator: " ")))
        }
    }

    private var summary: some View {
        let over = engine.phase == .gameOver
        let res = engine.results
        return VStack(spacing: 12) {
            if over {
                let won = engine.winnerTeam == myTeam
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 38, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
                Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(36)).foregroundStyle(Theme.ink)
            } else {
                Text(L("t.summary.title", engine.round + 1)).font(Theme.display(28)).foregroundStyle(Theme.ink)
            }
            if res.count == engine.teamCount {
                VStack(spacing: 0) {
                    row("", (0..<engine.teamCount).map(teamName), strong: false, header: true)
                    row(L("t.sum.cards"), res.map { "\($0.cards)" })
                    row(L("t.sum.points"), res.map { "\($0.cardPoints)" })
                    row(L("t.sum.tables"), res.map { "\($0.tables)" })
                    row(L("t.sum.most"), res.map { "\($0.most)" })
                    Divider().overlay(Theme.line).padding(.vertical, 4)
                    row(L("k.sum.round"), res.map { "\($0.total)" }, strong: true)
                    row(L("k.sum.total"), engine.scores.map { "\($0)" }, strong: true, gold: true)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.bg))
            }
            if over { Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle()) }
            else { Button(L("c.nextRound")) { withAnimation(.spring) { engine.nextHand() } }.buttonStyle(PrimaryButtonStyle()) }
        }
        .panel(padding: 20)
        .frame(maxWidth: 460)
    }

    private func row(_ title: String, _ values: [String], strong: Bool = false, header: Bool = false, gold: Bool = false) -> some View {
        HStack(spacing: 6) {
            Text(title).font(Theme.font(13, strong ? .bold : .medium)).foregroundStyle(strong ? Theme.ink : Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Array(values.enumerated()), id: \.offset) { _, v in
                Text(verbatim: v).font(Theme.font(header ? 12 : 14, header || strong ? .heavy : .semibold))
                    .foregroundStyle(gold ? Theme.gold : (header ? Theme.muted : Theme.ink))
                    .lineLimit(1).minimumScaleFactor(0.6).frame(width: 60, alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
    }
}
