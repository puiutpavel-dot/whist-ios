import SwiftUI
import Combine

extension Theme {
    static let dracula = Color(hex: 0xD9304A)
    static let draculaGradient = [Color(hex: 0x8B0F2A), Color(hex: 0x3A0A1E), Color(hex: 0x0B0510)]
    static let parchment = Color(hex: 0xE9DFC4)
    static let parchmentInk = Color(hex: 0x2A2118)
}

// MARK: - Meniul

private struct DRSession: Identifiable {
    let id = UUID()
    let resume: Bool
}

struct DraculaMenuView: View {
    @AppStorage("dr.done") private var done = 0
    @AppStorage("dr.best") private var best = 0
    @AppStorage("dr.bestHints") private var bestHints = 0
    @AppStorage("dr.markers") private var markers = true
    @State private var session: DRSession?
    @State private var askResume = false
    @State private var showRules = false

    var body: some View {
        SimpleGameMenu(title: L("dr.title"), tagline: L("dr.menu.tagline"), gradient: Theme.draculaGradient,
                       stats: [("\(done)", L("dr.stat.done")),
                               (best > 0 ? drTime(best) : "–", L("w.stat.best")),
                               (done > 0 ? "\(bestHints)" : "–", L("dr.stat.hints"))],
                       onPlay: {
                           if DraculaEngine.hasSave { askResume = true } else { session = DRSession(resume: false) }
                       },
                       onRules: { showRules = true },
                       art: { DraculaArt(size: 150) }) {
            MenuLabel(L("dr.menu.chapter"))
            Text(L("dr.menu.text"))
                .font(Theme.font(14, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Divider().overlay(Theme.line)
            Toggle(isOn: $markers) {
                Text(L("dr.menu.markers")).font(Theme.font(16, .semibold)).foregroundStyle(Theme.ink)
            }
            .tint(Theme.primary)
        }
        .confirmationDialog(L("dr.menu.savedTitle"), isPresented: $askResume, titleVisibility: .visible) {
            Button(L("dr.menu.continue")) { session = DRSession(resume: true) }
            Button(L("dr.menu.restart"), role: .destructive) { session = DRSession(resume: false) }
        }
        .fullScreenCover(item: $session) { s in
            DraculaGameView(resume: s.resume) { seconds, hints in
                done += 1
                if best == 0 || seconds < best {
                    best = seconds
                    bestHints = hints
                }
            }
        }
        .sheet(isPresented: $showRules) { DraculaRulesView() }
    }
}

struct DraculaRulesView: View {
    var body: some View {
        SimpleRulesView(title: L("dr.r.title"), color: Theme.dracula, rules: [
            ("flag.checkered", L("dr.r.goal.t"), L("dr.r.goal.x")),
            ("hand.tap.fill", L("dr.r.tap.t"), L("dr.r.tap.x")),
            ("key.fill", L("dr.r.items.t"), L("dr.r.items.x")),
            ("book.closed.fill", L("dr.r.notes.t"), L("dr.r.notes.x")),
            ("lightbulb.fill", L("dr.r.hint.t"), L("dr.r.hint.x")),
        ])
    }
}

/// Desenul din meniu: castelul pe deal, cu luna în spate și o fereastră aprinsă.
struct DraculaArt: View {
    var size: CGFloat = 150

    var body: some View {
        Canvas { ctx, s in
            let k = s.width / 150
            ctx.scaleBy(x: k, y: k)
            let dark = Color(hex: 0x12060C)
            ctx.fill(Path(ellipseIn: CGRect(x: 58, y: 6, width: 84, height: 84)), with: .color(Color(hex: 0xF4E3B0)))
            ctx.fill(Path(ellipseIn: CGRect(x: 104, y: 26, width: 14, height: 14)), with: .color(Color(hex: 0xE2CC92)))
            ctx.fill(Path(ellipseIn: CGRect(x: 82, y: 54, width: 9, height: 9)), with: .color(Color(hex: 0xE2CC92)))

            var hill = Path()
            hill.move(to: CGPoint(x: 0, y: 150))
            hill.addQuadCurve(to: CGPoint(x: 150, y: 150), control: CGPoint(x: 78, y: 78))
            hill.closeSubpath()
            ctx.fill(hill, with: .color(dark))

            ctx.fill(Path(CGRect(x: 56, y: 74, width: 46, height: 48)), with: .color(dark))
            ctx.fill(Path(CGRect(x: 46, y: 54, width: 16, height: 68)), with: .color(dark))
            ctx.fill(Path(CGRect(x: 94, y: 62, width: 14, height: 60)), with: .color(dark))
            var roofs = Path()
            roofs.addLines([CGPoint(x: 42, y: 56), CGPoint(x: 54, y: 30), CGPoint(x: 66, y: 56)])
            roofs.closeSubpath()
            roofs.addLines([CGPoint(x: 90, y: 64), CGPoint(x: 101, y: 42), CGPoint(x: 112, y: 64)])
            roofs.closeSubpath()
            roofs.addLines([CGPoint(x: 62, y: 76), CGPoint(x: 70, y: 62), CGPoint(x: 88, y: 62), CGPoint(x: 96, y: 76)])
            roofs.closeSubpath()
            ctx.fill(roofs, with: .color(dark))
            ctx.fill(Path(roundedRect: CGRect(x: 51, y: 70, width: 6, height: 10), cornerRadius: 3), with: .color(Color(hex: 0xFFC44D)))

            // liliecii
            let bats: [(CGFloat, CGFloat, CGFloat)] = [(24, 34, 1.0), (40, 18, 0.7), (128, 100, 0.8)]
            for b in bats {
                var p = Path()
                p.move(to: CGPoint(x: b.0 - 9 * b.2, y: b.1 - 3 * b.2))
                p.addQuadCurve(to: CGPoint(x: b.0, y: b.1), control: CGPoint(x: b.0 - 4 * b.2, y: b.1 - 7 * b.2))
                p.addQuadCurve(to: CGPoint(x: b.0 + 9 * b.2, y: b.1 - 3 * b.2), control: CGPoint(x: b.0 + 4 * b.2, y: b.1 - 7 * b.2))
                ctx.stroke(p, with: .color(dark), lineWidth: 2.4 * b.2)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Scena cu locurile de atins

struct DRSceneView: View {
    let game: DRGame
    var animated = true
    var markers = true
    let onTap: (DRSpot) -> Void
    @State private var pulse = false

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / DRScene.size.width
            ZStack(alignment: .topLeading) {
                TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !animated)) { tl in
                    Canvas { ctx, _ in
                        ctx.scaleBy(x: k, y: k)
                        DRScene.draw(&ctx, game: game, t: animated ? tl.date.timeIntervalSinceReferenceDate : 3.0)
                    }
                }
                ForEach(DRScene.hotspots(game)) { h in
                    spotButton(h, k)
                }
            }
        }
        .aspectRatio(DRScene.size.width / DRScene.size.height, contentMode: .fit)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    private func isPassage(_ spot: DRSpot) -> Bool {
        if spot == .fireplace { return game.flag(.fireplaceOpen) }
        return DRGame.destination(of: spot) != nil
    }

    private func spotButton(_ h: DRScene.Hotspot, _ k: CGFloat) -> some View {
        Button {
            onTap(h.spot)
        } label: {
            ZStack {
                Color.clear
                if DRScene.isExitChip(h.spot) {
                    exitChip(h.spot)
                } else if markers {
                    marker(passage: isPassage(h.spot))
                }
            }
            .frame(width: h.rect.width * k, height: h.rect.height * k)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: h.rect.midX * k, y: h.rect.midY * k)
    }

    private func exitChip(_ spot: DRSpot) -> some View {
        let name = DRGame.destination(of: spot)?.title ?? ""
        return HStack(spacing: 6) {
            Image(systemName: "arrow.uturn.backward").font(.system(size: 12, weight: .bold))
            Text(name).font(Theme.font(13, .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Capsule().fill(.black.opacity(0.6)))
        .overlay(Capsule().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1))
    }

    private func marker(passage: Bool) -> some View {
        ZStack {
            Circle().fill(Theme.gold.opacity(pulse ? 0.10 : 0.22))
                .frame(width: 26, height: 26)
            Circle().strokeBorder(Theme.gold.opacity(pulse ? 0.45 : 0.9), lineWidth: 1.5)
                .frame(width: pulse ? 26 : 18, height: pulse ? 26 : 18)
            if passage {
                Image(systemName: "arrow.up").font(.system(size: 10, weight: .heavy)).foregroundStyle(Theme.gold)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Ecranul de joc

struct DraculaGameView: View {
    @StateObject private var engine: DraculaEngine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("dr.markers") private var markers = true
    @State private var showNotes = false
    @State private var reported = false
    private let frozen: Bool
    private let onFinish: (Int, Int) -> Void
    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(resume: Bool, onFinish: @escaping (Int, Int) -> Void) {
        _engine = StateObject(wrappedValue: DraculaEngine(resume: resume))
        self.onFinish = onFinish
        frozen = false
    }

    /// Pentru capturi: o stare pregătită, fără animații și fără salvare.
    init(engine: DraculaEngine) {
        _engine = StateObject(wrappedValue: engine)
        onFinish = { _, _ in }
        frozen = true
    }

    var body: some View {
        ZStack {
            Color(hex: 0x08070A).ignoresSafeArea()
            VStack(spacing: 10) {
                topBar
                DRSceneView(game: engine.game, animated: !frozen, markers: markers) { engine.tap($0) }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
                narration
                bottomBar
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 6)

            if engine.game.finished { ending }
        }
        .sheet(item: $engine.sheet) { sheet in
            switch sheet {
            case .code: DRCodeView(engine: engine)
            case .emblems: DREmblemView(engine: engine)
            case .doc(let id): DRDocView(doc: DRDoc(id: id))
            }
        }
        .sheet(isPresented: $showNotes) { DRNotesView(clues: engine.state.clues) }
        .onReceive(clock) { _ in
            if !frozen, scenePhase == .active, engine.sheet == nil, !showNotes { engine.tick() }
        }
        .onChange(of: engine.game.finished) { _, finished in
            guard finished, !frozen, !reported else { return }
            reported = true
            onFinish(engine.state.seconds, engine.state.hints)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active, !frozen { engine.pause() }
        }
    }

    private var topBar: some View {
        HStack {
            IconButton(system: "xmark") {
                engine.pause()
                dismiss()
            }
            Spacer()
            VStack(spacing: 2) {
                Text(engine.state.room.title).font(Theme.display(24)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(L("dr.subtitle", drTime(engine.state.seconds)))
                    .font(Theme.font(13, .medium)).foregroundStyle(Theme.muted).monospacedDigit()
            }
            Spacer()
            IconButton(system: "book.closed") { showNotes = true }
                .accessibilityLabel(L("dr.notes.title"))
        }
        .padding(.top, 4)
    }

    private var narration: some View {
        ScrollView {
            Text(L(engine.message))
                .font(.system(size: 16, weight: .regular, design: .serif))
                .foregroundStyle(Theme.ink.opacity(0.92))
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .id(engine.message)
                .transition(.opacity)
        }
        .frame(maxWidth: .infinity, minHeight: 84, maxHeight: 110)
        .panel(padding: 14)
        .animation(.easeInOut(duration: 0.25), value: engine.message)
    }

    private var bottomBar: some View {
        HStack(spacing: 8) {
            if engine.state.items.isEmpty {
                Text(L("dr.inv.empty")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
            }
            ForEach(engine.state.items, id: \.self) { item in
                Button { engine.show(item: item) } label: { itemChip(item) }
                    .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
            Button { engine.useHint() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill").font(.system(size: 14, weight: .bold))
                    Text(L("dr.hint.btn")).font(Theme.font(14, .bold))
                }
                .foregroundStyle(Color.black)
                .padding(.horizontal, 14).padding(.vertical, 11)
                .background(Capsule().fill(Theme.gold))
            }
            .buttonStyle(.plain)
            .disabled(frozen || engine.game.finished)
        }
        .frame(height: 46)
    }

    private func itemChip(_ item: DRItem) -> some View {
        let lit = item == .lantern && engine.game.flag(.lanternLit)
        return Image(systemName: item.icon)
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(lit ? Theme.gold : Theme.ink)
            .frame(width: 44, height: 44)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.raised))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(lit ? Theme.gold.opacity(0.7) : Theme.line, lineWidth: 1))
            .accessibilityLabel(lit ? L("dr.item.lanternLit") : L("dr.item.\(item.rawValue)"))
    }

    private var ending: some View {
        ZStack {
            Color.black.opacity(0.94).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: "clock.fill").font(.system(size: 34, weight: .bold)).foregroundStyle(Theme.gold)
                        .padding(.top, 40)
                    Text(L("dr.end.title")).font(Theme.display(34)).foregroundStyle(Theme.gold)
                        .multilineTextAlignment(.center)
                    Text(L("dr.end.text"))
                        .font(.system(size: 17, weight: .regular, design: .serif))
                        .foregroundStyle(Theme.ink.opacity(0.92))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 6) {
                        Text(L("dr.end.time", drTime(engine.state.seconds)))
                        Text(L("dr.end.hints", engine.state.hints))
                    }
                    .font(Theme.font(15, .bold)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .panel(padding: 14)
                    Text(L("dr.end.next")).font(Theme.font(14, .semibold)).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                    Button(L("dr.end.menu")) { dismiss() }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.bottom, 30)
                }
                .padding(.horizontal, 24)
            }
        }
        .transition(.opacity)
    }
}

// MARK: - Încuietori și texte

private struct DRShake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(animatableData * .pi * 4), y: 0))
    }
}

/// Sertarul paznicului: patru cifre, cu săgeți sus și jos.
struct DRCodeView: View {
    @ObservedObject var engine: DraculaEngine
    @State private var digits = [0, 0, 0, 0]
    @State private var wrong = false

    var body: some View {
        VStack(spacing: 16) {
            Text(L("dr.code.title")).font(Theme.display(28)).foregroundStyle(Theme.ink)
            Text(wrong ? L("dr.code.wrong") : L("dr.code.text"))
                .font(Theme.font(15, .medium)).foregroundStyle(wrong ? Theme.red : Theme.muted)
            HStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { i in
                    wheel(i)
                }
            }
            .modifier(DRShake(animatableData: CGFloat(engine.wrongCode)))
            .animation(.linear(duration: 0.4), value: engine.wrongCode)
            Button(L("dr.code.try")) { engine.tryCode(digits) }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface.ignoresSafeArea())
        .presentationDetents([.medium])
        .onChange(of: engine.wrongCode) { _, _ in wrong = true }
    }

    private func wheel(_ i: Int) -> some View {
        VStack(spacing: 6) {
            Button {
                digits[i] = (digits[i] + 1) % 10
                wrong = false
                Haptics.tap()
            } label: {
                Image(systemName: "chevron.up").font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                    .frame(width: 58, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.soft))
            }
            .buttonStyle(.plain)
            Text(verbatim: "\(digits[i])")
                .font(.system(size: 40, weight: .black, design: .monospaced)).foregroundStyle(Color.black)
                .frame(width: 58, height: 68)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.gold))
            Button {
                digits[i] = (digits[i] + 9) % 10
                wrong = false
                Haptics.tap()
            } label: {
                Image(systemName: "chevron.down").font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.ink)
                    .frame(width: 58, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.soft))
            }
            .buttonStyle(.plain)
        }
    }
}

/// Pecețile de deasupra vetrei: atingi una ca s-o rotești la semnul următor.
struct DREmblemView: View {
    @ObservedObject var engine: DraculaEngine

    private var solved: Bool { engine.game.flag(.fireplaceOpen) }

    var body: some View {
        VStack(spacing: 18) {
            Text(L("dr.emb.title")).font(Theme.display(28)).foregroundStyle(Theme.ink)
            Text(solved ? L("dr.fire.open") : L("dr.emb.text"))
                .font(Theme.font(15, .medium)).foregroundStyle(solved ? Theme.gold : Theme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { i in
                    seal(i)
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface.ignoresSafeArea())
        .presentationDetents([.medium])
        .task(id: solved) {
            guard solved else { return }
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if Task.isCancelled { return }
            engine.sheet = nil
        }
    }

    private func seal(_ i: Int) -> some View {
        let value = engine.state.discs[i] % DRScene.symbolIcons.count
        return Button {
            engine.rotate(i)
        } label: {
            ZStack {
                Circle().fill(Color(hex: 0x8A847C))
                Circle().strokeBorder(solved ? Theme.gold : Color(hex: 0x4A4541), lineWidth: 4)
                Image(systemName: DRScene.symbolIcons[value])
                    .font(.system(size: 34, weight: .bold)).foregroundStyle(Color(hex: 0x2A2624))
            }
            .frame(width: 88, height: 88)
            .rotationEffect(.degrees(Double(engine.state.discs[i]) * 90))
            .animation(.spring(response: 0.35), value: engine.state.discs[i])
        }
        .buttonStyle(.plain)
        .disabled(solved)
        .accessibilityLabel(L("dr.sym.\(value)"))
    }
}

/// Un bilet, un caiet sau o scrisoare, pe hârtie îngălbenită.
struct DRDocView: View {
    let doc: DRDoc
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(doc.title)
                        .font(.system(size: 24, weight: .bold, design: .serif))
                    Text(doc.text)
                        .font(.system(size: 17, weight: .regular, design: .serif))
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Theme.parchmentInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            Button(L("w.done")) { dismiss() }
                .buttonStyle(PrimaryButtonStyle(color: Theme.accentDk))
                .padding(.horizontal, 24).padding(.bottom, 16).padding(.top, 8)
        }
        .background(Theme.parchment.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

/// Carnetul: tot ce s-a citit până acum.
struct DRNotesView: View {
    let clues: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if clues.isEmpty {
                        Text(L("dr.notes.empty")).font(Theme.font(15, .medium)).foregroundStyle(Theme.muted)
                            .padding(.top, 40)
                    }
                    ForEach(clues, id: \.self) { id in
                        note(DRDoc(id: id))
                    }
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(L("dr.notes.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("w.done")) { dismiss() }.font(Theme.font(17, .bold))
                }
            }
        }
    }

    private func note(_ doc: DRDoc) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(doc.title).font(.system(size: 18, weight: .bold, design: .serif))
            Text(doc.text).font(.system(size: 15, weight: .regular, design: .serif)).lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.parchmentInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.parchment))
    }
}
