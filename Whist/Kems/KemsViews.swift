import SwiftUI

extension Theme {
    /// Culoarea Kems: portocaliu-corai.
    static let kems = Color(hex: 0xF4743B)
    static let kemsGradient = [Color(hex: 0xE2552B), Color(hex: 0x8A2A1B), Color(hex: 0x2B0B08)]
}

/// Desenul din meniu: patru dame.
struct KemsArt: View {
    var cardWidth: CGFloat = 46
    var body: some View {
        ZStack {
            ForEach(Array(Suit.allCases.enumerated()), id: \.offset) { i, s in
                CardView(card: Card(suit: s, rank: 12), width: cardWidth)
                    .rotationEffect(.degrees((Double(i) - 1.5) * 14), anchor: .bottom)
                    .offset(x: (CGFloat(i) - 1.5) * cardWidth * 0.34)
            }
        }
    }
}

// MARK: - Meniu

struct KemsMenuView: View {
    @AppStorage("kems.players") private var playerCount = 4
    @AppStorage("kems.target") private var target = 3
    @AppStorage("kems.difficulty") private var difficulty = 1
    @AppStorage("speed") private var speed = 1.0
    @AppStorage("kems.games") private var gamesPlayed = 0
    @AppStorage("kems.wins") private var gamesWon = 0
    @AppStorage("kems.rounds") private var roundsWon = 0
    @State private var playing = false
    @State private var showRules = false

    private var settings: KemsSettings {
        KemsSettings(players: playerCount, targetWins: target,
                     difficulty: MacaoDifficulty(rawValue: difficulty) ?? .medium, speed: speed)
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                VStack(spacing: 20) {
                    hero.padding(.top, 8)
                    VStack(spacing: 12) {
                        Button(L("w.menu.new")) { playing = true }.buttonStyle(PrimaryButtonStyle())
                        Button(L("w.menu.rules")) { showRules = true }.buttonStyle(SecondaryButtonStyle())
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        Text(L("w.menu.settings")).font(Theme.display(22)).foregroundStyle(Theme.ink)
                        label(L("w.menu.players"))
                        Pills(options: [2, 3, 4, 5, 6], selection: $playerCount) { "\($0)" }
                        Divider().overlay(Theme.line)
                        label(L("m.menu.target"))
                        Pills(options: [1, 3, 5], selection: $target) { "\($0)" }
                        Text(L("m.menu.playersLine", playerCount - 1, target))
                            .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                        Divider().overlay(Theme.line)
                        label(L("c.menu.difficulty"))
                        Pills(options: [0, 1, 2], selection: $difficulty) { MacaoDifficulty(rawValue: $0)?.title ?? "" }
                        Divider().overlay(Theme.line)
                        label(L("w.menu.speed"))
                        Pills(options: [0.6, 1.0, 1.8], selection: $speed) {
                            $0 < 0.9 ? L("w.speed.slow") : ($0 < 1.5 ? L("w.speed.normal") : L("w.speed.fast"))
                        }
                    }
                    .panel(padding: 20)
                    HStack(spacing: 12) {
                        stat("\(gamesPlayed)", L("w.stat.games"))
                        stat("\(gamesWon)", L("w.stat.wins"))
                        stat("\(roundsWon)", L("m.stat.rounds"))
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
        }
        .fullScreenCover(isPresented: $playing) {
            KemsGameView(settings: settings) { won, rounds in
                gamesPlayed += 1
                if won { gamesWon += 1 }
                roundsWon += rounds
            }
        }
        .sheet(isPresented: $showRules) { KemsRulesView() }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: Theme.kemsGradient, startPoint: .topTrailing, endPoint: .bottomLeading))
            KemsArt(cardWidth: 62)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.trailing, 50).padding(.top, 30)
            VStack(alignment: .leading, spacing: 6) {
                GoldTag(text: L("w.menu.new.tag"))
                Text(verbatim: "KEMS").font(Theme.display(58)).foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                Text(L("kems.menu.tagline")).font(Theme.font(15, .semibold)).foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: 230, alignment: .leading)
            }
            .padding(20)
        }
        .frame(height: 250)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.display(30)).foregroundStyle(Theme.ink)
            Text(title.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .panel(padding: 14)
    }

    private func label(_ s: String) -> some View {
        Text(s.uppercased()).font(.system(size: 12, weight: .heavy)).kerning(0.6).foregroundStyle(Theme.muted)
    }
}

// MARK: - Masa

struct KemsGameView: View {
    @StateObject private var engine: KemsEngine
    @Environment(\.dismiss) private var dismiss
    let onFinish: (Bool, Int) -> Void
    @State private var give: [Card] = []
    @State private var take: [Card] = []
    @State private var confirmQuit = false
    @State private var showRules = false
    @State private var reported = false

    init(settings: KemsSettings, onFinish: @escaping (Bool, Int) -> Void) {
        _engine = StateObject(wrappedValue: KemsEngine(settings: settings))
        self.onFinish = onFinish
    }

    init(engine: KemsEngine, give: [Card] = [], take: [Card] = []) {
        _engine = StateObject(wrappedValue: engine)
        _give = State(initialValue: give)
        _take = State(initialValue: take)
        _reported = State(initialValue: true)
        onFinish = { _, _ in }
    }

    private var myTurn: Bool { engine.phase == .playing && engine.current == engine.human }
    private var canSwap: Bool { myTurn && !give.isEmpty && give.count == take.count }

    var body: some View {
        ZStack {
            Theme.backdrop
            GeometryReader { geo in
                let compact = geo.size.height < 720
                VStack(spacing: compact ? 8 : 12) {
                    topBar
                    HStack(spacing: 6) {
                        ForEach(engine.players.dropFirst()) { p in
                            KemsOpponentView(player: p, engine: engine)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    table(compact: compact, width: geo.size.width - 28)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(TableFelt())
                    statusLine
                    actionPanel.frame(height: 60)
                    hand(compact: compact, width: geo.size.width - 28)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
            if engine.phase != .playing {
                Color.black.opacity(0.6).ignoresSafeArea().transition(.opacity)
                KemsSummaryView(engine: engine,
                                onNext: { withAnimation(.spring) { engine.nextRound() } },
                                onExit: { dismiss() })
                    .padding(20)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.phase)
        .sheet(isPresented: $showRules) { KemsRulesView() }
        .confirmationDialog(L("w.quit.title"), isPresented: $confirmQuit, titleVisibility: .visible) {
            Button(L("w.quit.yes"), role: .destructive) { engine.stop(); dismiss() }
            Button(L("w.quit.no"), role: .cancel) {}
        }
        .onChange(of: engine.current) { _, _ in clear() }
        .onChange(of: engine.table) { _, _ in take = take.filter { engine.table.contains($0) } }
        .onChange(of: engine.phase) { _, p in
            clear()
            guard p == .gameOver, !reported else { return }
            reported = true
            let me = engine.players[engine.human]
            onFinish(me.roundsWon >= engine.settings.targetWins, me.roundsWon)
        }
        .onDisappear { engine.stop() }
    }

    private func clear() {
        give = []
        take = []
    }

    private var topBar: some View {
        HStack {
            IconButton(system: "xmark") {
                if engine.phase == .gameOver { dismiss() } else { confirmQuit = true }
            }
            Spacer()
            VStack(spacing: 2) {
                Text(L("c.round", engine.round + 1)).font(Theme.display(24)).foregroundStyle(Theme.ink)
                Text(L("m.target", engine.settings.targetWins)).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
            }
            Spacer()
            IconButton(system: "book.closed") { showRules = true }
                .accessibilityLabel(L("w.menu.rules"))
        }
        .padding(.top, 4)
    }

    // MARK: Cele patru cărți de pe masă

    private func table(compact: Bool, width: CGFloat) -> some View {
        let w = min(compact ? 66 : 78, (width - 60) / 4)
        return VStack(spacing: 10) {
            Text(L("kems.table").uppercased()).font(.system(size: 11, weight: .heavy)).kerning(0.6).foregroundStyle(Theme.muted)
            HStack(spacing: 10) {
                ForEach(engine.table) { c in
                    let on = take.contains(c)
                    CardView(card: c, width: w, glow: on)
                        .offset(y: on ? 10 : 0)
                        .onTapGesture { if let l = toggled(c, in: take) { take = l } }
                        .transition(.asymmetric(insertion: .scale(scale: 0.6).combined(with: .opacity), removal: .opacity))
                }
            }
            HStack(spacing: 6) {
                Text(L("kems.passes", engine.passes, engine.n)).font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
                Text(verbatim: "·").foregroundStyle(Theme.muted)
                Text(L("kems.stock", engine.stock.count)).font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 10)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: take)
    }

    private func hand(compact: Bool, width: CGFloat) -> some View {
        let w = min(compact ? 74 : 86, (width - 36) / 4)
        return HStack(spacing: 12) {
            ForEach(engine.players[engine.human].hand) { c in
                let on = give.contains(c)
                CardView(card: c, width: w, glow: on)
                    .offset(y: on ? -14 : 0)
                    .onTapGesture { if let l = toggled(c, in: give) { give = l } }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: w * 1.42 + 20, alignment: .bottom)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: give)
    }

    /// Lista cu cartea adăugată sau scoasă; `nil` dacă acum nu poți alege cărți.
    private func toggled(_ c: Card, in list: [Card]) -> [Card]? {
        guard myTurn, !engine.humanHasKems else {
            if engine.phase == .playing { Haptics.warning() }
            return nil
        }
        var l = list
        if let i = l.firstIndex(of: c) { l.remove(at: i) } else { l.append(c) }
        Haptics.tap()
        return l
    }

    private var statusLine: some View {
        let p = engine.players[engine.current]
        return VStack(spacing: 2) {
            Text(p.isHuman ? L("w.turn.you") : L("w.turn.playing", p.name))
                .font(Theme.font(16, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
            Text(detailLine).font(Theme.font(13, .semibold)).foregroundStyle(myTurn ? Theme.gold : Theme.muted)
                .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var detailLine: String {
        if engine.humanHasKems { return L("kems.hint.shout") }
        guard myTurn else { return engine.lastEvent ?? L("kems.hint") }
        if !give.isEmpty || !take.isEmpty, give.count != take.count { return L("kems.hint.match", take.count, give.count) }
        switch KemsBot.choose(for: engine.human, engine: engine, mistakes: false) {
        case .pass: return L("c.tip", L("kems.tip.pass"))
        case .swap(let g, let t):
            return L("c.tip", L("kems.tip.swap", t.map(\.label).joined(separator: " "), g.map(\.label).joined(separator: " ")))
        }
    }

    @ViewBuilder
    private var actionPanel: some View {
        if engine.humanHasKems {
            Button { engine.shoutKems() } label: {
                Text(verbatim: "KEMS!").font(Theme.display(36)).foregroundStyle(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(Capsule().fill(Theme.gold))
                    .shadow(color: Theme.gold.opacity(0.5), radius: 14, y: 4)
            }
            .buttonStyle(.plain)
        } else if myTurn {
            HStack(spacing: 8) {
                pill(give.count > 1 ? L("kems.act.swapN", give.count) : L("kems.act.swap"), "arrow.up.arrow.down", primary: true, enabled: canSwap) {
                    let g = give, t = take
                    clear()
                    engine.humanSwap(give: g, take: t)
                }
                pill(L("kems.act.pass"), "forward.fill", primary: false, enabled: true) {
                    clear()
                    engine.humanPass()
                }
            }
        } else {
            Color.clear
        }
    }

    private func pill(_ title: String, _ icon: String, primary: Bool, enabled: Bool, _ action: @escaping () -> Void) -> some View {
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

struct KemsOpponentView: View {
    let player: KemsPlayer
    @ObservedObject var engine: KemsEngine

    var body: some View {
        let isTurn = engine.current == player.id && engine.phase == .playing
        VStack(spacing: 4) {
            AvatarView(name: player.name, index: player.id, size: 26)
                .overlay(Circle().strokeBorder(Theme.gold, lineWidth: isTurn ? 3 : 0).padding(-3))
            Text(verbatim: player.name).font(Theme.font(12, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: -8) {
                ForEach(0..<KemsRules.handSize, id: \.self) { _ in CardBackView(width: 16, emblem: "K") }
            }
            Text(L("m.wins", player.roundsWon)).font(Theme.font(10, .semibold)).foregroundStyle(Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.vertical, 8).padding(.horizontal, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(isTurn ? Theme.raised.opacity(0.9) : Theme.surface.opacity(0.75)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(isTurn ? Theme.gold : Theme.line, lineWidth: isTurn ? 1.5 : 1))
    }
}

// MARK: - Rezumat: toate mâinile pe față

struct KemsSummaryView: View {
    @ObservedObject var engine: KemsEngine
    let onNext: () -> Void
    let onExit: () -> Void

    var body: some View {
        let over = engine.phase == .gameOver
        let rec = engine.history.last
        VStack(spacing: 14) {
            if over {
                let won = engine.players[engine.human].roundsWon >= engine.settings.targetWins
                Image(systemName: won ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 40, weight: .bold)).foregroundStyle(won ? Theme.gold : Theme.primary)
                Text(won ? L("w.won") : L("w.gameOver")).font(Theme.display(38)).foregroundStyle(Theme.ink)
            } else if let w = rec?.winner {
                Text(L("kems.summary.title", engine.players[w].name)).font(Theme.display(32)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            } else {
                Text(L("kems.summary.draw")).font(Theme.display(28)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            }
            VStack(spacing: 6) {
                ForEach(engine.players) { p in
                    HStack(spacing: 8) {
                        AvatarView(name: p.name, index: p.id, size: 28)
                        Text(p.name).font(Theme.font(15, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                        Spacer(minLength: 4)
                        HStack(spacing: -10) {
                            ForEach(rec?.hands[p.id] ?? []) { c in CardView(card: c, width: 30) }
                        }
                        Text(L("m.wins", p.roundsWon)).font(Theme.font(13, .heavy)).foregroundStyle(Theme.primary)
                            .lineLimit(1).minimumScaleFactor(0.7).frame(width: 74, alignment: .trailing)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(rec?.winner == p.id ? Theme.soft : Theme.bg))
                }
            }
            if over { Button(L("w.backToMenu"), action: onExit).buttonStyle(PrimaryButtonStyle()) }
            else { Button(L("c.nextRound"), action: onNext).buttonStyle(PrimaryButtonStyle()) }
        }
        .panel(padding: 20)
        .frame(maxWidth: 460)
    }
}

// MARK: - Reguli

struct KemsRulesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    rule("flag.checkered", L("kems.r.goal.t"), L("kems.r.goal.x"))
                    rule("person.3.fill", L("kems.r.setup.t"), L("kems.r.setup.x"))
                    rule("arrow.up.arrow.down", L("kems.r.turn.t"), L("kems.r.turn.x"))
                    rule("forward.fill", L("kems.r.pass.t"), L("kems.r.pass.x"))
                    rule("megaphone.fill", L("kems.r.shout.t"), L("kems.r.shout.x"))
                    rule("trophy.fill", L("kems.r.score.t"), L("kems.r.score.x"))
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(L("kems.r.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("w.done")) { dismiss() }.font(Theme.font(17, .bold))
                }
            }
        }
    }

    private func rule(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.kems)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.soft))
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(Theme.font(17, .bold)).foregroundStyle(Theme.ink)
                Text(text).font(Theme.font(15, .regular)).foregroundStyle(Theme.ink.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .panel(padding: 16)
    }
}
