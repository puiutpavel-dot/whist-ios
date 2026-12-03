import SwiftUI

extension Theme {
    /// Culoarea Șepticii: albastru-petrol.
    static let septica = Color(hex: 0x3B82C4)
    static let septicaGradient = [Color(hex: 0x2B6CB0), Color(hex: 0x1A365D), Color(hex: 0x0A1628)]
}

/// Desenul din meniu: un zece, un as și șeptarul care le taie.
struct SepticaArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        let cards = [Card(suit: .clubs, rank: 10), Card(suit: .diamonds, rank: 14), Card(suit: .hearts, rank: 7)]
        ZStack {
            ForEach(Array(cards.enumerated()), id: \.offset) { i, c in
                CardView(card: c, width: cardWidth)
                    .rotationEffect(.degrees(Double(i - 1) * 16), anchor: .bottom)
                    .offset(x: CGFloat(i - 1) * cardWidth * 0.42, y: i == 2 ? -cardWidth * 0.12 : 0)
            }
        }
    }
}

// MARK: - Meniu comun pentru jocurile simple

/// Antetul și rama de meniu folosite de Șeptică, Război și Păcălici.
struct SimpleGameMenu<Art: View, Settings: View>: View {
    let title: String
    let tagline: String
    let gradient: [Color]
    let stats: [(String, String)]
    let onPlay: () -> Void
    let onRules: () -> Void
    @ViewBuilder let art: () -> Art
    @ViewBuilder let settings: () -> Settings

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                VStack(spacing: 20) {
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(LinearGradient(colors: gradient, startPoint: .topTrailing, endPoint: .bottomLeading))
                        art()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                            .padding(.trailing, 46).padding(.top, 30)
                        VStack(alignment: .leading, spacing: 6) {
                            GoldTag(text: L("w.menu.new.tag"))
                            Text(verbatim: title).font(Theme.display(54)).foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Text(tagline).font(Theme.font(15, .semibold)).foregroundStyle(.white.opacity(0.85))
                                .frame(maxWidth: 240, alignment: .leading)
                        }
                        .padding(20)
                    }
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .padding(.top, 8)
                    VStack(spacing: 12) {
                        Button(L("w.menu.new"), action: onPlay).buttonStyle(PrimaryButtonStyle())
                        Button(L("w.menu.rules"), action: onRules).buttonStyle(SecondaryButtonStyle())
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        Text(L("w.menu.settings")).font(Theme.display(22)).foregroundStyle(Theme.ink)
                        settings()
                    }
                    .panel(padding: 20)
                    HStack(spacing: 12) {
                        ForEach(Array(stats.enumerated()), id: \.offset) { _, s in
                            VStack(spacing: 4) {
                                Text(s.0).font(Theme.display(30)).foregroundStyle(Theme.ink)
                                Text(s.1.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                            .panel(padding: 14)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
    }
}

struct MenuLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased()).font(.system(size: 12, weight: .heavy)).kerning(0.6).foregroundStyle(Theme.muted)
    }
}

/// Ecran de reguli din perechi (titlu, text).
struct SimpleRulesView: View {
    let title: String
    let color: Color
    let rules: [(icon: String, title: String, text: String)]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(Array(rules.enumerated()), id: \.offset) { _, r in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: r.icon).font(.system(size: 18, weight: .bold)).foregroundStyle(color)
                                .frame(width: 40, height: 40)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.soft))
                            VStack(alignment: .leading, spacing: 6) {
                                Text(r.title).font(Theme.font(17, .bold)).foregroundStyle(Theme.ink)
                                Text(r.text).font(Theme.font(15, .regular)).foregroundStyle(Theme.ink.opacity(0.8))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .panel(padding: 16)
                    }
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("w.done")) { dismiss() }.font(Theme.font(17, .bold))
                }
            }
        }
    }
}

/// Bara de sus comună: închide, titlu pe două rânduri, reguli.
struct SimpleTopBar: View {
    let title: String
    let subtitle: String
    let onClose: () -> Void
    let onRules: () -> Void
    var body: some View {
        HStack {
            IconButton(system: "xmark", action: onClose)
            Spacer()
            VStack(spacing: 2) {
                Text(title).font(Theme.display(24)).foregroundStyle(Theme.ink)
                Text(subtitle).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer()
            IconButton(system: "book.closed", action: onRules).accessibilityLabel(L("w.menu.rules"))
        }
        .padding(.top, 4)
    }
}

/// Căsuța unui adversar: avatar, nume, două rânduri de text.
struct SimpleOpponentTile: View {
    let name: String
    let index: Int
    let line1: String
    let line2: String
    let active: Bool
    var tag: String? = nil
    var body: some View {
        VStack(spacing: 4) {
            AvatarView(name: name, index: index, size: 28)
                .overlay(Circle().strokeBorder(Theme.gold, lineWidth: active ? 3 : 0).padding(-3))
            Text(verbatim: name).font(Theme.font(12, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            Text(line1).font(Theme.font(11, .semibold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
            Text(line2).font(Theme.font(11, .semibold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
            if let tag {
                Text(tag.uppercased()).font(.system(size: 8, weight: .heavy)).foregroundStyle(Theme.gold)
            }
        }
        .padding(.vertical, 8).padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(active ? Theme.raised.opacity(0.9) : Theme.surface.opacity(0.75)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(active ? Theme.gold : Theme.line, lineWidth: active ? 1.5 : 1))
    }
}

struct SimplePill: View {
    let title: String
    let icon: String
    var primary = true
    var enabled = true
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(Theme.font(15, .bold))
                .foregroundStyle(primary ? Theme.onPrimary : Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Capsule().fill(primary ? Theme.primary : Theme.raised))
                .overlay(Capsule().strokeBorder(primary ? .clear : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }
}

// MARK: - Șeptică: meniu

struct SepticaMenuView: View {
    @AppStorage("septica.players") private var playerCount = 2
    @AppStorage("septica.target") private var target = 3
    @AppStorage("septica.difficulty") private var difficulty = 1
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("septica.games") private var gamesPlayed = 0
    @AppStorage("septica.wins") private var gamesWon = 0
    @AppStorage("septica.rounds") private var roundsWon = 0
    @State private var playing = false
    @State private var showRules = false

    private var settings: SepticaSettings {
        SepticaSettings(players: playerCount, targetWins: target,
                        difficulty: MacaoDifficulty(rawValue: difficulty) ?? .medium, speed: speed)
    }

    var body: some View {
        SimpleGameMenu(title: L("s.title"), tagline: L("s.menu.tagline"), gradient: Theme.septicaGradient,
                       stats: [("\(gamesPlayed)", L("w.stat.games")), ("\(gamesWon)", L("w.stat.wins")), ("\(roundsWon)", L("m.stat.rounds"))],
                       onPlay: { playing = true }, onRules: { showRules = true },
                       art: { SepticaArt(cardWidth: 62) }) {
            MenuLabel(L("w.menu.players"))
            Pills(options: [2, 3, 4], selection: $playerCount) { "\($0)" }
            Text(L(playerCount == 4 ? "s.menu.mode4" : (playerCount == 3 ? "s.menu.mode3" : "s.menu.mode2")))
                .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
            Divider().overlay(Theme.line)
            MenuLabel(L("m.menu.target"))
            Pills(options: [1, 3, 5], selection: $target) { "\($0)" }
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
            SepticaGameView(settings: settings) { won, rounds in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                roundsWon += rounds
            }
        }
        .sheet(isPresented: $showRules) { SepticaRulesView() }
    }
}

struct SepticaRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("s.r.title"), color: Theme.septica, rules: [
            ("flag.checkered", L("s.r.goal.t"), L("s.r.goal.x")),
            ("rectangle.on.rectangle", L("s.r.cards.t"), L("s.r.cards.x")),
            ("arrow.triangle.2.circlepath", L("s.r.trick.t"), L("s.r.trick.x")),
            ("scissors", L("s.r.cut.t"), L("s.r.cut.x")),
            ("arrow.uturn.forward", L("s.r.continue.t"), L("s.r.continue.x")),
            ("trophy.fill", L("s.r.score.t"), L("s.r.score.x")),
        ])
    }
}

// MARK: - Șeptică: masa

struct SepticaGameView: View {
    @StateObject private var engine: SepticaEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: SepticaSettings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: SepticaEngine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: SepticaEngine) {
        _engine = StateObject(wrappedValue: engine)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    private var myTurn: Bool { engine.phase == .playing && engine.current == engine.human && engine.stage != .collect }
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
                VStack(spacing: compact ? 8 : 12) {
                    SimpleTopBar(title: L("c.round", engine.round + 1), subtitle: L("m.target", engine.settings.targetWins),
                                 onClose: { if engine.phase == .gameOver { dismiss() } else { confirmQuit = true } },
                                 onRules: { showRules = true })
                    HStack(spacing: 6) {
                        ForEach(engine.players.dropFirst()) { p in
                            SimpleOpponentTile(name: p.name, index: p.id,
                                               line1: p.hand.count == 1 ? L("w.cards.one") : L("w.cards.n", p.hand.count),
                                               line2: L("s.points", engine.points[engine.team(of: p.id)]),
                                               active: engine.current == p.id && engine.phase == .playing && engine.stage != .collect,
                                               tag: engine.n == 4 && engine.team(of: p.id) == myTeam ? L("k.partner") : nil)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    table(compact: compact)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(TableFelt())
                    statusLine
                    Group {
                        if myTurn && engine.stage == .decide {
                            SimplePill(title: L("s.act.yield"), icon: "hand.raised.fill", primary: false) { engine.humanYield() }
                        } else {
                            Color.clear
                        }
                    }
                    .frame(height: 46)
                    hand(compact: compact, width: geo.size.width - 28)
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
        .sheet(isPresented: $showRules) { SepticaRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.phase) { _, p in
            guard p == .gameOver, !reported else { return }
            reported = true
            onFinish(engine.winnerTeam == myTeam, engine.handsWon[myTeam])
        }
        .onDisappear { engine.stop() }
    }

    /// Levata: câte un rând de cărți pentru fiecare tur, în ordinea în care s-au pus.
    private func table(compact: Bool) -> some View {
        let rows = stride(from: 0, to: engine.trick.count, by: engine.n).map { Array(engine.trick[$0..<min($0 + engine.n, engine.trick.count)]) }
        let w: CGFloat = rows.count > 2 ? 36 : (compact ? 46 : 54)
        return VStack(spacing: 8) {
            HStack(spacing: 12) {
                Label("\(engine.stock.count)", systemImage: "rectangle.stack.fill")
                    .font(Theme.font(12, .bold)).foregroundStyle(Theme.muted)
                Text(L("s.onTable", engine.trickPoints)).font(Theme.font(12, .bold))
                    .foregroundStyle(engine.trickPoints > 0 ? Theme.gold : Theme.muted)
            }
            if rows.isEmpty {
                Text(L("s.hint.lead")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted.opacity(0.8))
                    .frame(maxHeight: .infinity)
            } else {
                VStack(spacing: 4) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 8) {
                            ForEach(row) { play in
                                VStack(spacing: 2) {
                                    CardView(card: play.card, width: w,
                                             glow: engine.stage == .collect && play == engine.trick.last(where: { $0.player == engine.holder && engine.takes($0.card) }))
                                    Text(verbatim: engine.players[play.player].name)
                                        .font(.system(size: 9, weight: .heavy)).foregroundStyle(play.player == engine.holder ? Theme.gold : Theme.muted)
                                        .lineLimit(1)
                                }
                                .transition(.scale(scale: 1.3).combined(with: .opacity))
                            }
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.vertical, 10)
    }

    private var statusLine: some View {
        let p = engine.players[engine.current]
        let title: String = engine.stage == .collect ? (engine.lastEvent ?? "") : (p.isHuman ? L("w.turn.you") : L("w.turn.playing", p.name))
        return VStack(spacing: 2) {
            Text(title).font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.8)
            Text(detailLine).font(Theme.font(13, .semibold)).foregroundStyle(myTurn ? Theme.gold : Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private var detailLine: String {
        let score = (0..<engine.teamCount).map { "\(teamName($0)) \(engine.points[$0])" }.joined(separator: " · ")
        guard myTurn else { return score }
        switch SepticaBot.choose(for: engine.human, engine: engine, mistakes: false) {
        case .yield: return L("c.tip", L("s.tip.yield"))
        case .play(let c): return L("c.tip", L(engine.stage == .decide ? "s.tip.continue" : "s.tip.play", c.label))
        }
    }

    private func hand(compact: Bool, width: CGFloat) -> some View {
        let w = min(compact ? 74 : 86, (width - 36) / 4)
        return HStack(spacing: 12) {
            ForEach(engine.players[engine.human].hand) { c in
                let ok = myTurn && engine.isLegal(.play(c), for: engine.human)
                CardView(card: c, width: w, dimmed: myTurn && !ok, glow: myTurn && engine.stage == .decide && ok)
                    .offset(y: ok ? -8 : 0)
                    .onTapGesture { engine.humanPlay(c) }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: w * 1.42 + 16, alignment: .bottom)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: engine.players[engine.human].hand)
    }

    private var summary: some View {
        let over = engine.phase == .gameOver
        let rec = engine.history.last
        return VStack(spacing: 14) {
            if over {
                let won = engine.winnerTeam == myTeam
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
                Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else if let w = rec?.winner {
                Text(L("s.summary.title", teamName(w))).font(Theme.display(30)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            } else {
                Text(L("s.summary.draw")).font(Theme.display(30)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            }
            VStack(spacing: 6) {
                ForEach(0..<engine.teamCount, id: \.self) { t in
                    HStack {
                        Text(teamName(t)).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text(L("s.points", rec?.points[t] ?? 0)).font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
                        Text(L("m.wins", engine.handsWon[t])).font(Theme.font(15, .heavy)).foregroundStyle(Theme.primary)
                            .frame(width: 90, alignment: .trailing).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(t == myTeam ? Theme.soft : Theme.bg))
                }
            }
            if over { Button(L("w.backToMenu")) { dismiss() }.buttonStyle(PrimaryButtonStyle()) }
            else { Button(L("c.nextRound")) { withAnimation(.spring) { engine.nextHand() } }.buttonStyle(PrimaryButtonStyle()) }
        }
        .panel(padding: 20)
        .frame(maxWidth: 440)
    }
}
