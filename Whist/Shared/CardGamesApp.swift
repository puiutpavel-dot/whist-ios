import SwiftUI
import Combine

@main
struct CardGamesApp: App {
    init() {
        if AppShots.shot == 1 { WhistShots.prepareHomeStats() }
        if WhistShots.isStress { AppShots.runStress() }
        // Cine a jucat deja Avioane online e conectat la Game Center din pornire, ca să primească invitațiile.
        if AppShots.shot == nil, UserDefaults.standard.bool(forKey: GameViewModel.gameCenterUsedKey) {
            _ = GameViewModel.shared
            GameCenter.shared.authenticate()
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let shot = AppShots.shot, shot >= 2 {
                    AppShots.screen(for: shot)
                } else {
                    HubView()
                }
            }
            .preferredColorScheme(.dark)
            .tint(Theme.gold)
        }
    }
}

// MARK: - Meniul principal

enum CardGame: String, Hashable, CaseIterable, Identifiable {
    case whist, remi, rentz, septica, cruce, macao, canasta, tabinet, s66, kems, pacalici, razboi, avioane, castel, goldengoal, zidul, xo, tintar, paper, dracula
    var id: String { rawValue }
}

/// Rândurile din meniu: fiecare categorie e o linie de cărți care se derulează orizontal.
enum GameShelf: String, CaseIterable, Identifiable {
    case cards, football, board, adventure
    var id: String { rawValue }
    var title: String { L("hub.sec.\(rawValue)") }
    var icon: String {
        switch self {
        case .cards: return "suit.spade.fill"
        case .football: return "soccerball"
        case .board: return "square.grid.3x3.fill"
        case .adventure: return "moon.stars.fill"
        }
    }
    var games: [CardGame] {
        switch self {
        case .cards: return [.whist, .remi, .rentz, .septica, .cruce, .macao, .canasta, .tabinet, .s66, .kems, .pacalici, .razboi, .castel]
        case .football: return [.goldengoal, .zidul, .paper]
        case .board: return [.avioane, .xo, .tintar]
        case .adventure: return [.dracula]
        }
    }
}

struct HubView: View {
    @State private var path: [CardGame] = []
    @State private var showIdea = false

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Theme.backdrop
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L("hub.title")).font(Theme.display(46)).foregroundStyle(Theme.ink)
                            Text(L("hub.subtitle")).font(Theme.font(15, .semibold)).foregroundStyle(Theme.muted)
                        }
                        .padding(.top, 12)
                        .padding(.horizontal, 20)

                        ForEach(GameShelf.allCases) { shelf in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 7) {
                                    Image(systemName: shelf.icon).font(.system(size: 12, weight: .bold))
                                    Text(shelf.title.uppercased()).font(Theme.font(13, .heavy)).tracking(1.2)
                                    Text(verbatim: "\(shelf.games.count)")
                                        .font(Theme.font(12, .bold)).foregroundStyle(Theme.muted)
                                    Spacer(minLength: 0)
                                }
                                .foregroundStyle(Theme.gold)
                                .padding(.horizontal, 20)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(shelf.games) { g in
                                            Button { path.append(g) } label: { GameTile(game: g) }
                                                .buttonStyle(TileButtonStyle())
                                        }
                                    }
                                    .scrollTargetLayout()
                                }
                                .contentMargins(.horizontal, 20, for: .scrollContent)
                                .scrollTargetBehavior(.viewAligned)
                            }
                        }

                        Button { showIdea = true } label: { IdeaTile() }
                            .buttonStyle(TileButtonStyle())
                            .padding(.top, 2)
                            .padding(.horizontal, 20)

                        Text(L("hub.footer"))
                            .font(Theme.font(12, .medium)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4).padding(.bottom, 24)
                            .padding(.horizontal, 20)
                    }
                }
            }
            .navigationTitle(L("hub.back"))
            // invitație acceptată la Avioane (din notificare sau din Game Center) → deschidem jocul
            .onReceive(GameCenter.shared.$inviteAccepted.dropFirst()) { _ in
                if path.last != .avioane { path = [.avioane] }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showIdea) { IdeaView() }
            .navigationDestination(for: CardGame.self) { g in
                Group {
                    switch g {
                    case .whist: WhistHomeView()
                    case .remi: RemiMenuView()
                    case .rentz: RentzMenuView()
                    case .avioane: AvioaneRootView()
                    case .castel: CastelMenuView()
                    case .macao: MacaoMenuView()
                    case .canasta: CanastaMenuView()
                    case .kems: KemsMenuView()
                    case .goldengoal: GoldenGoalRootView()
                    case .zidul: WallMenuView()
                    case .xo: XOMenuView()
                    case .tintar: TintarMenuView()
                    case .paper: PaperMenuView()
                    case .cruce: CruceMenuView()
                    case .tabinet: TabinetMenuView()
                    case .s66: S66MenuView()
                    case .septica: SepticaMenuView()
                    case .razboi: RazboiMenuView()
                    case .pacalici: PacaliciMenuView()
                    case .dracula: DraculaMenuView()
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
            }
        }
    }
}

private struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

/// Cartea fiecărui joc din meniu: culoare proprie, desen propriu, nume și o descriere scurtă.
private struct GameTile: View {
    let game: CardGame

    private var colors: [Color] {
        switch game {
        case .whist: return [Theme.accent, Theme.accentDk, Color(hex: 0x3A0209)]
        case .remi: return [Color(hex: 0x0F6B45), Color(hex: 0x074029), Color(hex: 0x03190F)]
        case .rentz: return [Theme.violet, Color(hex: 0x3B2E9E), Color(hex: 0x17123F)]
        case .avioane: return [Color(hex: 0x1D5C8C), Color(hex: 0x0E2F4D), Color(hex: 0x06131F)]
        case .castel: return Theme.castleGradient
        case .macao: return Theme.macaoGradient
        case .canasta: return Theme.canastaGradient
        case .kems: return Theme.kemsGradient
        case .goldengoal: return Theme.goldenGoalGradient
        case .zidul: return Theme.wallGradient
        case .xo: return Theme.xoGradient
        case .tintar: return Theme.tintarGradient
        case .paper: return Theme.paperGradient
        case .cruce: return Theme.cruceGradient
        case .tabinet: return Theme.tabinetGradient
        case .s66: return Theme.s66Gradient
        case .septica: return Theme.septicaGradient
        case .razboi: return Theme.razboiGradient
        case .pacalici: return Theme.pacaliciGradient
        case .dracula: return Theme.draculaGradient
        }
    }
    private var title: String {
        switch game {
        case .whist: return "WHIST"
        case .remi: return "REMI"
        case .rentz: return "RENȚ"
        case .avioane: return "AVIOANE"
        case .castel: return L("c.title")
        case .macao: return "MACAO"
        case .canasta: return "CANASTA"
        case .kems: return "KEMS"
        case .goldengoal: return "GOLDEN GOAL"
        case .zidul: return L("wb.title")
        case .xo: return L("xo.title")
        case .tintar: return L("tn.title")
        case .paper: return L("ps.title")
        case .cruce: return L("u.title")
        case .tabinet: return L("t.title")
        case .s66: return "66"
        case .septica: return L("s.title")
        case .razboi: return L("z.title")
        case .pacalici: return L("p.title")
        case .dracula: return L("dr.title")
        }
    }
    private var desc: String { L("hub.\(game.rawValue).desc") }
    private var players: String {
        switch game {
        case .whist, .rentz: return "3–6"
        case .remi: return "2–4"
        case .avioane, .xo, .tintar, .paper: return "1–2"
        case .castel, .macao, .canasta, .septica, .razboi, .pacalici, .tabinet: return "2–4"
        case .cruce: return "4"
        case .s66: return "2"
        case .goldengoal, .zidul, .dracula: return "1"
        case .kems: return "2–6"
        }
    }

    static let size = CGSize(width: 200, height: 280)

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topTrailing, endPoint: .bottomLeading))
            // desenul jocului, micșorat, în colțul de sus
            art
                .frame(width: 150, height: 150)
                .scaleEffect(0.78, anchor: .topTrailing)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.trailing, 6).padding(.top, 10)
            // umbră sub text, ca titlul să se citească peste desen
            LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: title).font(Theme.display(32)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .shadow(color: .black.opacity(0.35), radius: 5, y: 2)
                Text(desc).font(Theme.font(12, .semibold)).foregroundStyle(.white.opacity(0.9))
                    .lineLimit(4).minimumScaleFactor(0.85)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 60, maxHeight: 60, alignment: .topLeading)
                HStack(spacing: 8) {
                    Label(players, systemImage: "person.2.fill")
                        .font(Theme.font(12, .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .background(Capsule().fill(.black.opacity(0.3)))
                    Spacer(minLength: 0)
                    Image(systemName: "play.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.onPrimary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Theme.primary))
                        .accessibilityLabel(L("hub.play"))
                }
                .padding(.top, 3)
            }
            .padding(14)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private var art: some View {
        switch game {
        case .whist:
            ZStack {
                ForEach(0..<5) { i in
                    CardBackView(width: 50)
                        .rotationEffect(.degrees(Double(i - 2) * 16), anchor: .bottom)
                        .offset(y: -20)
                }
                CardView(card: Card(suit: .spades, rank: 14), width: 48)
                    .rotationEffect(.degrees(-8)).offset(x: -14, y: 34)
                CardView(card: Card(suit: .hearts, rank: 13), width: 48)
                    .rotationEffect(.degrees(9)).offset(x: 18, y: 38)
            }
        case .remi:
            VStack(spacing: 8) {
                HStack(spacing: 3) {
                    ForEach(Array([(TileColor.blue, 11), (.blue, 12), (.blue, 13)].enumerated()), id: \.offset) { i, t in
                        TileView(tile: Tile(id: -10 - i, color: t.0, number: t.1), size: .hand)
                    }
                }
                HStack(spacing: 3) {
                    TileView(tile: Tile(id: -20, color: .red, number: 7), size: .hand)
                    TileView(tile: Tile(id: -21, color: nil, number: 0), size: .hand)
                    TileView(tile: Tile(id: -22, color: .black, number: 7), size: .hand)
                }
            }
            .rotationEffect(.degrees(-6))
        case .rentz:
            ZStack {
                ForEach(Array([Suit.hearts, .clubs, .spades].enumerated()), id: \.offset) { i, s in
                    VStack(spacing: -46) {
                        ForEach([12, 11, 10], id: \.self) { r in CardView(card: Card(suit: s, rank: r), width: 38) }
                    }
                    .offset(x: CGFloat(i - 1) * 42)
                }
            }
        case .avioane:
            AvioaneTileArt()
        case .castel:
            CastleTowerArt(levels: 5, cardWidth: 40).rotationEffect(.degrees(4))
        case .septica:
            SepticaArt(cardWidth: 50).offset(x: -18, y: 8)
        case .razboi:
            RazboiArt(cardWidth: 50).offset(x: -6, y: 8)
        case .pacalici:
            PacaliciArt(cardWidth: 48).offset(x: -26, y: 8)
        case .cruce:
            CruceArt(cardWidth: 50).offset(x: -22, y: 6)
        case .tabinet:
            TabinetArt(cardWidth: 48).offset(x: -8, y: 8)
        case .s66:
            S66Art(cardWidth: 52).offset(x: -8, y: 8)
        case .goldengoal:
            GoldenGoalArt(size: 84).offset(x: -18, y: 14)
        case .zidul:
            WallArt(cell: 28).offset(x: -10, y: 14)
        case .xo:
            XOArt(cell: 40).offset(x: -12, y: 12)
        case .tintar:
            TintarArt(size: 132).offset(x: -8, y: 6)
        case .paper:
            PaperArt(size: 116).offset(x: -14, y: 10)
        case .kems:
            KemsArt(cardWidth: 50).offset(x: -16, y: 8)
        case .canasta:
            CanastaArt(cardWidth: 44).offset(x: -6, y: 10)
        case .macao:
            MacaoFanArt(cardWidth: 50).offset(x: -10, y: 8)
        case .dracula:
            DraculaArt(size: 150)
        }
    }
}

/// Desenul din cartea Avioane: o grilă de radar cu un avion (botul, aripile, corpul, coada) și o lovitură.
private struct AvioaneTileArt: View {
    private let cell: CGFloat = 22
    // avionul cu botul în sus: (rând, coloană) pe o grilă 6×6
    private let plane: Set<[Int]> = [[0, 2], [1, 0], [1, 1], [1, 2], [1, 3], [1, 4], [2, 2], [3, 1], [3, 2], [3, 3]]
    private let misses: Set<[Int]> = [[4, 4], [0, 5], [5, 0]]

    var body: some View {
        VStack(spacing: 2) {
            ForEach(0..<6, id: \.self) { r in
                HStack(spacing: 2) {
                    ForEach(0..<6, id: \.self) { c in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(fill(r, c))
                            .frame(width: cell, height: cell)
                            .overlay {
                                if r == 0 && c == 2 {
                                    Image(systemName: "flame.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                                } else if misses.contains([r, c]) {
                                    Circle().fill(.white.opacity(0.55)).frame(width: 6, height: 6)
                                }
                            }
                    }
                }
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.black.opacity(0.25)))
        .rotationEffect(.degrees(-8))
    }

    private func fill(_ r: Int, _ c: Int) -> Color {
        if r == 0 && c == 2 { return Theme.accent }
        if plane.contains([r, c]) { return Theme.gold.opacity(0.9) }
        return .white.opacity(0.08)
    }
}
