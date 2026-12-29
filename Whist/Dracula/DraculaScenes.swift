import SwiftUI

/// Camerele castelului, desenate din forme simple pe o pânză de 360 × 400 de puncte
/// (se mărește după lățimea ecranului). Fiecare loc care poate fi atins are un dreptunghi în aceleași coordonate.
enum DRScene {
    static let size = CGSize(width: 360, height: 400)
    static let symbolIcons = ["bird.fill", "moon.fill", "pawprint.fill", "crown.fill"]

    struct Hotspot: Identifiable {
        let spot: DRSpot
        let rect: CGRect
        var id: String { spot.rawValue }
    }

    static func hotspots(_ game: DRGame) -> [Hotspot] {
        game.spots.map { Hotspot(spot: $0, rect: rect(of: $0)) }
    }

    /// Ieșirile din cameră apar ca buton cu numele camerei, în josul scenei.
    static func isExitChip(_ spot: DRSpot) -> Bool {
        switch spot {
        case .guardExit, .hallExit, .libraryExit, .bedroomExit, .stairExit: return true
        default: return false
        }
    }

    static func rect(of spot: DRSpot) -> CGRect {
        switch spot {
        case .gate: return R(4, 200, 62, 130)
        case .doorHall: return R(150, 170, 60, 95)
        case .plaque: return R(220, 192, 44, 32)
        case .lanternHook: return R(264, 228, 28, 44)
        case .doorGuard: return R(296, 200, 56, 120)
        case .well: return R(128, 280, 104, 100)

        case .keyBoard: return R(128, 70, 104, 70)
        case .phone: return R(28, 108, 50, 74)
        case .register: return R(194, 222, 78, 32)
        case .matches: return R(88, 226, 42, 30)
        case .drawer: return R(136, 270, 88, 40)

        case .doorLibrary: return R(6, 150, 60, 170)
        case .clock: return R(72, 124, 48, 200)
        case .portrait: return R(150, 46, 60, 74)
        case .fireplace: return R(126, 150, 136, 170)
        case .stairsUp: return R(280, 140, 76, 180)

        case .shelf: return R(268, 60, 84, 260)
        case .painting: return R(136, 62, 88, 68)
        case .journal: return R(136, 232, 88, 44)

        case .window: return R(140, 60, 80, 110)
        case .mirror: return R(258, 86, 72, 128)
        case .trunk: return R(190, 250, 120, 90)

        case .candle: return R(66, 232, 58, 66)
        case .watch: return R(208, 192, 58, 46)
        case .footprints: return R(146, 286, 96, 60)

        case .guardExit, .hallExit, .libraryExit, .bedroomExit, .stairExit:
            return R(100, 358, 160, 34)
        }
    }

    // MARK: Unelte de desen

    static func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: x, y: y, width: w, height: h)
    }

    static func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static func box(_ c: inout GraphicsContext, _ r: CGRect, _ color: Color, _ radius: CGFloat = 0) {
        c.fill(Path(roundedRect: r, cornerRadius: radius), with: .color(color))
    }

    private static func oval(_ c: inout GraphicsContext, _ r: CGRect, _ color: Color) {
        c.fill(Path(ellipseIn: r), with: .color(color))
    }

    private static func poly(_ c: inout GraphicsContext, _ pts: [CGPoint], _ color: Color) {
        var p = Path()
        p.addLines(pts)
        p.closeSubpath()
        c.fill(p, with: .color(color))
    }

    private static func line(_ c: inout GraphicsContext, _ a: CGPoint, _ b: CGPoint, _ color: Color, _ width: CGFloat = 1) {
        var p = Path()
        p.move(to: a)
        p.addLine(to: b)
        c.stroke(p, with: .color(color), lineWidth: width)
    }

    private static func glow(_ c: inout GraphicsContext, _ center: CGPoint, _ radius: CGFloat, _ color: Color) {
        let r = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        c.fill(Path(ellipseIn: r),
               with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), center: center, startRadius: 0, endRadius: radius))
    }

    private static func vertical(_ c: inout GraphicsContext, _ r: CGRect, _ colors: [Color]) {
        c.fill(Path(r), with: .linearGradient(Gradient(colors: colors), startPoint: P(r.midX, r.minY), endPoint: P(r.midX, r.maxY)))
    }

    /// Dreptunghi cu partea de sus rotunjită, ca o ușă sau o fereastră boltită.
    private static func arch(_ r: CGRect) -> Path {
        let rad = r.width / 2
        var p = Path()
        p.move(to: P(r.minX, r.maxY))
        p.addLine(to: P(r.minX, r.minY + rad))
        p.addArc(center: P(r.midX, r.minY + rad), radius: rad, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        p.addLine(to: P(r.maxX, r.maxY))
        p.closeSubpath()
        return p
    }

    private static func icon(_ c: inout GraphicsContext, _ name: String, _ at: CGPoint, _ size: CGFloat, _ color: Color) {
        c.draw(Text(Image(systemName: name)).font(.system(size: size, weight: .bold)).foregroundColor(color), at: at)
    }

    private static func flash(_ t: Double) -> Double {
        let ph = t.truncatingRemainder(dividingBy: 11)
        return (ph < 0.12 || (ph > 0.26 && ph < 0.34)) ? 1 : 0
    }

    private static func rain(_ c: inout GraphicsContext, _ t: Double, in r: CGRect, count: Int) {
        for i in 0..<count {
            let x = r.minX + CGFloat((i * 37) % 97) / 97 * r.width
            let travel = (t * 260 + Double(i * 53)).truncatingRemainder(dividingBy: Double(r.height))
            let y = r.minY + CGFloat(travel)
            line(&c, P(x, y), P(x - 2, y + 9), .white.opacity(0.16), 1)
        }
    }

    /// Întunericul din jurul felinarului: lumină caldă jos, la mijloc, beznă spre margini.
    private static func lantern(_ c: inout GraphicsContext, _ t: Double, strength: Double = 0.82) {
        let flicker = CGFloat(sin(t * 7) * 6 + sin(t * 13) * 3)
        let center = P(180, 290)
        c.fill(Path(R(0, 0, 360, 400)),
               with: .radialGradient(Gradient(colors: [.clear, .black.opacity(strength)]),
                                     center: center, startRadius: 70, endRadius: 300 + flicker))
        glow(&c, center, 150 + flicker, Color(hex: 0xF2A441).opacity(0.10))
    }

    // MARK: Camerele

    static func draw(_ c: inout GraphicsContext, game: DRGame, t: Double) {
        switch game.state.room {
        case .courtyard: courtyard(&c, game, t)
        case .guardRoom: guardRoom(&c, game, t)
        case .hall: hall(&c, game, t)
        case .library: library(&c, game, t)
        case .bedroom: bedroom(&c, game, t)
        case .stair: stair(&c, game, t)
        }
    }

    private static func courtyard(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        let stone = Color(hex: 0x3B3A46)
        let stoneDark = Color(hex: 0x2A2934)
        let roof = Color(hex: 0x3A1620)
        vertical(&c, R(0, 0, 360, 400), [Color(hex: 0x080B1C), Color(hex: 0x1A1D3A), Color(hex: 0x2B2342)])
        glow(&c, P(296, 46), 70, Color(hex: 0xC9D4FF).opacity(0.30))
        oval(&c, R(282, 32, 28, 28), Color(hex: 0xE8EDFF).opacity(0.9))
        oval(&c, R(236, 44, 110, 26), Color(hex: 0x10132B).opacity(0.92))
        oval(&c, R(40, 20, 150, 30), Color(hex: 0x10132B).opacity(0.7))

        // castelul
        box(&c, R(40, 120, 290, 200), stone)
        poly(&c, [P(84, 120), P(108, 90), P(244, 90), P(256, 120)], roof)
        box(&c, R(20, 70, 70, 250), stoneDark)
        poly(&c, [P(10, 72), P(55, 16), P(100, 72)], roof)
        box(&c, R(250, 52, 58, 268), stoneDark)
        poly(&c, [P(240, 54), P(279, 4), P(318, 54)], roof)
        for i in 0..<6 {
            line(&c, P(40, 150 + CGFloat(i) * 30), P(330, 150 + CGFloat(i) * 30), .black.opacity(0.12), 1)
        }
        // fereastra luminată din odaia de sus
        let lit = 0.75 + sin(t * 5) * 0.08
        glow(&c, P(55, 122), 34, Color(hex: 0xF2B441).opacity(0.35 * lit))
        c.fill(arch(R(46, 106, 18, 30)), with: .color(Color(hex: 0xF2B441).opacity(lit)))
        c.fill(arch(R(270, 86, 16, 28)), with: .color(Color(hex: 0x0C0D18)))
        c.fill(arch(R(104, 140, 16, 26)), with: .color(Color(hex: 0x0C0D18)))
        c.fill(arch(R(228, 138, 16, 26)), with: .color(Color(hex: 0x0C0D18)))

        // ușa sălii mari, cu trepte
        c.fill(arch(R(146, 166, 68, 99)), with: .color(Color(hex: 0x4A4855)))
        c.fill(arch(R(152, 172, 56, 93)), with: .color(Color(hex: 0x07060A)))
        if g.flag(.lanternLit) { glow(&c, P(180, 250), 30, Color(hex: 0xF2A441).opacity(0.10)) }
        box(&c, R(138, 264, 84, 8), Color(hex: 0x4A4855))
        box(&c, R(130, 272, 100, 8), Color(hex: 0x3E3C48))

        // placa de bronz
        box(&c, R(224, 196, 36, 24), Color(hex: 0x8A6A2F), 3)
        line(&c, P(230, 204), P(254, 204), Color(hex: 0x3A2C12), 1.5)
        line(&c, P(230, 210), P(254, 210), Color(hex: 0x3A2C12), 1.5)
        line(&c, P(236, 215), P(248, 215), Color(hex: 0xE9CF8B), 1.5)

        // ușa paznicului
        box(&c, R(296, 200, 56, 120), Color(hex: 0x3B2616), 4)
        box(&c, R(300, 204, 48, 112), Color(hex: 0x4A301C), 3)
        glow(&c, P(324, 226), 36, Color(hex: 0xE2A84B).opacity(0.30))
        box(&c, R(311, 214, 26, 22), Color(hex: 0xE2A84B).opacity(0.85), 2)
        line(&c, P(324, 214), P(324, 236), Color(hex: 0x3B2616), 2)
        oval(&c, R(304, 262, 6, 6), Color(hex: 0xB9973F))

        // felinarul din cui
        if !g.has(.lantern) {
            line(&c, P(278, 232), P(278, 242), Color(hex: 0x9A9AA6), 2)
            box(&c, R(271, 242, 14, 20), Color(hex: 0x23232B), 3)
            box(&c, R(274, 246, 8, 12), Color(hex: 0x6C7480).opacity(0.8), 1)
            box(&c, R(273, 262, 10, 3), Color(hex: 0x9A9AA6), 1)
        }

        // poarta
        box(&c, R(0, 196, 70, 138), Color(hex: 0x22212B))
        c.fill(arch(R(6, 204, 58, 126)), with: .color(Color(hex: 0x2B1C12)))
        for i in 0..<5 {
            line(&c, P(12 + CGFloat(i) * 12, 214), P(12 + CGFloat(i) * 12, 330), Color(hex: 0x15100B), 2)
        }
        line(&c, P(8, 270), P(62, 270), Color(hex: 0x8A8A94), 3)
        line(&c, P(8, 276), P(62, 264), Color(hex: 0x6A6A74), 2)
        box(&c, R(30, 264, 10, 12), Color(hex: 0xB9973F), 2)

        // curtea pietruită
        vertical(&c, R(0, 320, 360, 80), [Color(hex: 0x1C1C24), Color(hex: 0x0D0D12)])
        for i in 0..<18 {
            let x = CGFloat((i * 61) % 340) + 8
            let y = 332 + CGFloat((i * 29) % 58)
            oval(&c, R(x, y, 22, 7), .white.opacity(0.035))
        }

        // fântâna
        box(&c, R(146, 286, 6, 50), Color(hex: 0x3B2616))
        box(&c, R(208, 286, 6, 50), Color(hex: 0x3B2616))
        poly(&c, [P(134, 292), P(180, 266), P(226, 292)], roof)
        line(&c, P(150, 302), P(210, 302), Color(hex: 0x6A5A4A), 4)
        line(&c, P(180, 302), P(180, 330), Color(hex: 0x9A9AA6), 1.5)
        box(&c, R(140, 330, 80, 42), Color(hex: 0x4A4855), 6)
        oval(&c, R(140, 322, 80, 18), Color(hex: 0x5A5866))
        oval(&c, R(148, 325, 64, 12), Color(hex: 0x05050A))
        for i in 0..<3 {
            line(&c, P(140, 344 + CGFloat(i) * 9), P(220, 344 + CGFloat(i) * 9), .black.opacity(0.2), 1)
        }
        if g.flag(.wellRaised) {
            box(&c, R(172, 314, 16, 14), Color(hex: 0x6A4A2A), 2)
            line(&c, P(212, 302), P(226, 302), Color(hex: 0x9A9AA6), 3)
            line(&c, P(226, 302), P(226, 316), Color(hex: 0x9A9AA6), 3)
        }

        rain(&c, t, in: R(0, 0, 360, 400), count: 46)
        let f = flash(t)
        if f > 0 { box(&c, R(0, 0, 360, 400), .white.opacity(0.22)) }
        c.fill(Path(R(0, 0, 360, 400)),
               with: .radialGradient(Gradient(colors: [.clear, .black.opacity(g.flag(.lanternLit) ? 0.45 : 0.6)]),
                                     center: P(180, 250), startRadius: 120, endRadius: 330))
    }

    private static func guardRoom(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        box(&c, R(0, 0, 360, 290), Color(hex: 0x33271F))
        box(&c, R(0, 196, 360, 94), Color(hex: 0x2A1F18))
        line(&c, P(0, 196), P(360, 196), Color(hex: 0x4A382B), 3)
        vertical(&c, R(0, 290, 360, 110), [Color(hex: 0x1B140F), Color(hex: 0x0C0907)])

        // fereastra
        box(&c, R(282, 66, 62, 92), Color(hex: 0x4A382B), 3)
        vertical(&c, R(288, 72, 50, 80), [Color(hex: 0x0A0E22), Color(hex: 0x1E2140)])
        rain(&c, t, in: R(288, 72, 50, 80), count: 9)
        if flash(t) > 0 { box(&c, R(288, 72, 50, 80), .white.opacity(0.55)) }
        line(&c, P(313, 72), P(313, 152), Color(hex: 0x4A382B), 3)
        line(&c, P(288, 112), P(338, 112), Color(hex: 0x4A382B), 3)

        // panoul cu chei
        box(&c, R(128, 70, 104, 70), Color(hex: 0x4A331F), 4)
        box(&c, R(134, 76, 92, 58), Color(hex: 0x3A2616), 3)
        for i in 0..<3 {
            let x = 152 + CGFloat(i) * 28
            box(&c, R(x - 9, 86, 18, 7), Color(hex: 0xD8CBAA), 1)
            oval(&c, R(x - 2, 100, 5, 5), Color(hex: 0xB9973F))
            line(&c, P(x, 104), P(x, 112), Color(hex: 0xB9973F), 1.5)
        }

        // telefonul
        box(&c, R(34, 114, 38, 62), Color(hex: 0x0E0E12), 6)
        oval(&c, R(42, 138, 22, 22), Color(hex: 0x2A2A32))
        oval(&c, R(49, 145, 8, 8), Color(hex: 0x0E0E12))
        box(&c, R(30, 118, 46, 10), Color(hex: 0x1A1A20), 5)
        line(&c, P(40, 176), P(36, 210), Color(hex: 0x0E0E12), 2)

        // biroul
        glow(&c, P(74, 222), 90, Color(hex: 0xF2A441).opacity(0.22))
        box(&c, R(64, 214, 8, 36), Color(hex: 0x6A5A3A), 2)
        poly(&c, [P(54, 214), P(82, 214), P(76, 196), P(60, 196)], Color(hex: 0xE2A84B))
        box(&c, R(44, 250, 272, 14), Color(hex: 0x5A3D24), 3)
        box(&c, R(56, 264, 248, 84), Color(hex: 0x3F2A18), 3)
        let open = g.flag(.drawerOpen)
        box(&c, R(136, open ? 280 : 272, 88, 34), Color(hex: open ? 0x2C1D11 : 0x4E3520), 3)
        if open {
            box(&c, R(140, 274, 80, 8), Color(hex: 0x0A0705), 2)
        } else {
            for i in 0..<4 {
                box(&c, R(156 + CGFloat(i) * 13, 282, 10, 13), Color(hex: 0xB9973F), 2)
            }
        }
        box(&c, R(66, 276, 54, 26), Color(hex: 0x4E3520), 3)
        box(&c, R(240, 276, 54, 26), Color(hex: 0x4E3520), 3)
        oval(&c, R(90, 286, 6, 6), Color(hex: 0xB9973F))
        oval(&c, R(264, 286, 6, 6), Color(hex: 0xB9973F))

        // registrul
        box(&c, R(198, 230, 70, 20), Color(hex: 0xD8CBAA), 2)
        line(&c, P(233, 230), P(233, 250), Color(hex: 0x8A7A5A), 1.5)
        for i in 0..<3 {
            line(&c, P(204, 235 + CGFloat(i) * 5), P(228, 235 + CGFloat(i) * 5), Color(hex: 0x5A4A3A).opacity(0.6), 1)
            line(&c, P(238, 235 + CGFloat(i) * 5), P(262, 235 + CGFloat(i) * 5), Color(hex: 0x5A4A3A).opacity(0.6), 1)
        }
        // chibriturile
        if !g.flag(.matchesTaken) {
            box(&c, R(98, 238, 24, 12), Color(hex: 0xB33A2A), 2)
            box(&c, R(98, 238, 24, 4), Color(hex: 0xE9CF8B), 1)
        }
        // cana de ceai
        box(&c, R(150, 238, 12, 12), Color(hex: 0xCFC8BE), 2)

        lantern(&c, t, strength: 0.62)
    }

    private static func hall(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        box(&c, R(0, 0, 360, 320), Color(hex: 0x2E2522))
        for i in 0..<5 {
            line(&c, P(0, 60 + CGFloat(i) * 56), P(360, 60 + CGFloat(i) * 56), .black.opacity(0.14), 1)
        }
        box(&c, R(0, 0, 360, 20), Color(hex: 0x241710))
        for i in 0..<4 {
            box(&c, R(30 + CGFloat(i) * 96, 20, 12, 22), Color(hex: 0x241710))
        }
        vertical(&c, R(0, 320, 360, 80), [Color(hex: 0x1D1512), Color(hex: 0x0B0807)])
        for i in 0..<7 {
            line(&c, P(CGFloat(i) * 60, 320), P(CGFloat(i) * 60 - 30, 400), .black.opacity(0.3), 1)
        }

        // ușa bibliotecii
        c.fill(arch(R(6, 152, 60, 168)), with: .color(Color(hex: 0x4A4541)))
        if g.flag(.libraryOpen) {
            c.fill(arch(R(12, 158, 48, 162)), with: .color(Color(hex: 0x080605)))
            glow(&c, P(36, 280), 34, Color(hex: 0xF2A441).opacity(0.14))
            box(&c, R(12, 186, 10, 134), Color(hex: 0x3A2616))
        } else {
            c.fill(arch(R(12, 158, 48, 162)), with: .color(Color(hex: 0x3A2616)))
            line(&c, P(36, 170), P(36, 320), Color(hex: 0x24160C), 2)
            oval(&c, R(46, 246, 8, 8), Color(hex: 0x15100B))
            box(&c, R(12, 210, 48, 5), Color(hex: 0x24160C))
            box(&c, R(12, 280, 48, 5), Color(hex: 0x24160C))
        }

        // pendula
        box(&c, R(78, 128, 36, 192), Color(hex: 0x3A2414), 4)
        poly(&c, [P(74, 130), P(96, 114), P(118, 130)], Color(hex: 0x2A1A0E))
        oval(&c, R(82, 140, 28, 28), Color(hex: 0xE6DCC0))
        line(&c, P(96, 154), P(87, 154), Color(hex: 0x1A1410), 2)      // ora 9
        line(&c, P(96, 154), P(105, 148), Color(hex: 0x1A1410), 1.5)   // minutul 10
        box(&c, R(86, 180, 20, 110), Color(hex: 0x0C0806), 3)
        let swing = g.flag(.fireplaceOpen) ? CGFloat(sin(t * 3.2) * 6) : 0
        line(&c, P(96, 182), P(96 + swing, 262), Color(hex: 0xB9973F), 1.5)
        oval(&c, R(89 + swing, 258, 14, 14), Color(hex: 0xD9B654))

        // portretul
        box(&c, R(154, 50, 52, 66), Color(hex: 0x7A5A22), 3)
        box(&c, R(159, 55, 42, 56), Color(hex: 0x15100F), 1)
        poly(&c, [P(162, 111), P(168, 88), P(192, 88), P(198, 111)], Color(hex: 0x241414))
        oval(&c, R(172, 64, 16, 22), Color(hex: 0x7A6656))
        poly(&c, [P(170, 68), P(180, 58), P(190, 68), P(188, 62), P(172, 62)], Color(hex: 0x0A0606))
        line(&c, P(176, 80), P(184, 80), Color(hex: 0x2A1A14), 2)

        // șemineul
        box(&c, R(138, 150, 112, 36), Color(hex: 0x3D3936), 4)
        for i in 0..<3 {
            let cx = 164 + CGFloat(i) * 30
            let empty = i == 2 && !g.flag(.discPlaced)
            oval(&c, R(cx - 13, 155, 26, 26), Color(hex: 0x1A1716))
            if !empty {
                oval(&c, R(cx - 11, 157, 22, 22), Color(hex: 0x8A847C))
                icon(&c, symbolIcons[g.state.discs[i] % symbolIcons.count], P(cx, 168), 11, Color(hex: 0x2A2624))
            }
        }
        box(&c, R(120, 186, 148, 14), Color(hex: 0x6A645E), 2)
        box(&c, R(130, 200, 128, 120), Color(hex: 0x4A4541))
        for i in 0..<4 {
            line(&c, P(130, 224 + CGFloat(i) * 24), P(258, 224 + CGFloat(i) * 24), .black.opacity(0.2), 1)
        }
        c.fill(arch(R(156, 232, 76, 88)), with: .color(Color(hex: 0x050404)))
        if g.flag(.fireplaceOpen) {
            glow(&c, P(194, 262), 44, Color(hex: 0xF2B441).opacity(0.35 + sin(t * 6) * 0.05))
            for i in 0..<4 {
                let w = 56 - CGFloat(i) * 10
                box(&c, R(194 - w / 2, 306 - CGFloat(i) * 14, w, 12), Color(hex: 0x6A5A4A).opacity(0.9 - Double(i) * 0.15))
            }
        } else {
            box(&c, R(170, 306, 48, 6), Color(hex: 0x1A1513), 2)
            line(&c, P(176, 306), P(212, 300), Color(hex: 0x2A211C), 4)
        }

        // scara spre odaia de sus
        c.fill(arch(R(288, 120, 66, 110)), with: .color(Color(hex: 0x0A0808)))
        for i in 0..<6 {
            let y = 298 - CGFloat(i) * 24
            let x = 282 + CGFloat(i) * 6
            box(&c, R(x, y, 78 - CGFloat(i) * 6, 24), Color(hex: 0x3A3431))
            box(&c, R(x, y, 78 - CGFloat(i) * 6, 4), Color(hex: 0x5A524D))
        }
        line(&c, P(282, 268), P(316, 150), Color(hex: 0x3A2414), 4)

        lantern(&c, t)
    }

    private static func library(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        let spines: [Color] = [Color(hex: 0x6A2A22), Color(hex: 0x2A4A3A), Color(hex: 0x3A3460), Color(hex: 0x7A5A22), Color(hex: 0x4A3A30)]
        box(&c, R(0, 0, 360, 320), Color(hex: 0x2A201A))
        vertical(&c, R(0, 320, 360, 80), [Color(hex: 0x1D1512), Color(hex: 0x0B0807)])
        oval(&c, R(70, 330, 220, 50), Color(hex: 0x4A1A20).opacity(0.55))

        for side in 0..<2 {
            let x0: CGFloat = side == 0 ? 8 : 268
            box(&c, R(x0, 56, 84, 266), Color(hex: 0x3A2616), 3)
            for row in 0..<5 {
                let y = 64 + CGFloat(row) * 51
                box(&c, R(x0 + 5, y, 74, 44), Color(hex: 0x15100B))
                for col in 0..<8 {
                    let k = (row * 8 + col + side * 3)
                    let h = 30 + CGFloat((k * 7) % 12)
                    let isNew = side == 1 && row == 2 && col == 4
                    box(&c, R(x0 + 8 + CGFloat(col) * 8.7, y + 44 - h, 7, h), isNew ? Color(hex: 0xD8CBAA) : spines[k % spines.count], 1)
                }
            }
        }

        // tabloul
        var frame = c
        frame.translateBy(x: 180, y: 96)
        if !g.flag(.paintingMoved) { frame.rotate(by: .degrees(-9)) }
        frame.fill(Path(roundedRect: R(-40, -30, 80, 60), cornerRadius: 3), with: .color(Color(hex: 0x7A5A22)))
        frame.fill(Path(R(-34, -24, 68, 48)), with: .linearGradient(Gradient(colors: [Color(hex: 0x1A2140), Color(hex: 0x3A3A56)]),
                                                                 startPoint: P(0, -24), endPoint: P(0, 24)))
        var hill = Path()
        hill.addLines([P(-34, 24), P(-34, 8), P(-10, -4), P(8, 6), P(34, 0), P(34, 24)])
        hill.closeSubpath()
        frame.fill(hill, with: .color(Color(hex: 0x14201A)))
        frame.fill(Path(R(-16, -16, 10, 14)), with: .color(Color(hex: 0x0C0C14)))
        var cone = Path()
        cone.addLines([P(-18, -16), P(-11, -26), P(-4, -16)])
        cone.closeSubpath()
        frame.fill(cone, with: .color(Color(hex: 0x3A1620)))
        frame.fill(Path(ellipseIn: R(-13, -12, 3, 3)), with: .color(Color(hex: 0xF2B441)))
        line(&c, P(180, 50), P(180, 66), Color(hex: 0x15100B), 1)

        // biroul cu caietul
        box(&c, R(96, 270, 168, 12), Color(hex: 0x5A3D24), 3)
        box(&c, R(106, 282, 10, 60), Color(hex: 0x3F2A18))
        box(&c, R(244, 282, 10, 60), Color(hex: 0x3F2A18))
        box(&c, R(106, 282, 148, 22), Color(hex: 0x3F2A18), 2)
        poly(&c, [P(146, 268), P(150, 244), P(180, 250), P(180, 272)], Color(hex: 0xE6DCC0))
        poly(&c, [P(214, 268), P(210, 244), P(180, 250), P(180, 272)], Color(hex: 0xD8CBAA))
        for i in 0..<3 {
            line(&c, P(154, 252 + CGFloat(i) * 5), P(175, 256 + CGFloat(i) * 5), Color(hex: 0x5A4A3A).opacity(0.7), 1)
            line(&c, P(185, 256 + CGFloat(i) * 5), P(206, 252 + CGFloat(i) * 5), Color(hex: 0x5A4A3A).opacity(0.7), 1)
        }
        box(&c, R(232, 248, 8, 22), Color(hex: 0xCFC8BE), 2)
        box(&c, R(228, 268, 16, 4), Color(hex: 0x7A5A22), 1)
        line(&c, P(118, 258), P(128, 270), Color(hex: 0x15100B), 2)

        lantern(&c, t)
    }

    private static func bedroom(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        box(&c, R(0, 0, 360, 320), Color(hex: 0x2B2430))
        for i in 0..<9 {
            line(&c, P(20 + CGFloat(i) * 40, 0), P(20 + CGFloat(i) * 40, 320), .white.opacity(0.025), 6)
        }
        vertical(&c, R(0, 320, 360, 80), [Color(hex: 0x1D1512), Color(hex: 0x0B0807)])

        // fereastra
        c.fill(arch(R(140, 58, 80, 114)), with: .color(Color(hex: 0x4A4048)))
        c.fill(arch(R(147, 65, 66, 107)), with: .linearGradient(Gradient(colors: [Color(hex: 0x0A0E22), Color(hex: 0x232648)]),
                                                                startPoint: P(180, 65), endPoint: P(180, 172)))
        rain(&c, t, in: R(147, 80, 66, 92), count: 10)
        if flash(t) > 0 { c.fill(arch(R(147, 65, 66, 107)), with: .color(.white.opacity(0.5))) }
        line(&c, P(180, 65), P(180, 172), Color(hex: 0x4A4048), 3)
        line(&c, P(147, 120), P(213, 120), Color(hex: 0x4A4048), 3)
        box(&c, R(134, 172, 92, 8), Color(hex: 0x5A5058), 2)

        // patul
        box(&c, R(8, 214, 12, 120), Color(hex: 0x3A2616), 3)
        box(&c, R(14, 280, 154, 44), Color(hex: 0x3A2616), 3)
        box(&c, R(18, 262, 148, 26), Color(hex: 0x7A6F66), 5)
        box(&c, R(60, 262, 106, 26), Color(hex: 0x5A2A30), 5)
        box(&c, R(24, 250, 40, 18), Color(hex: 0xCFC8BE), 6)
        box(&c, R(160, 256, 10, 78), Color(hex: 0x3A2616), 3)

        // oglinda
        oval(&c, R(262, 90, 64, 120), Color(hex: 0x7A5A22))
        oval(&c, R(268, 96, 52, 108), Color(hex: 0x1E2630))
        glow(&c, P(294, 168), 22, Color(hex: 0xF2A441).opacity(0.28))
        if !g.flag(.mirrorSeen) {
            box(&c, R(284, 112, 20, 44), Color(hex: 0x05070A).opacity(0.75), 3)
        }
        line(&c, P(276, 112), P(290, 100), .white.opacity(0.12), 2)

        // cufărul
        if g.flag(.trunkOpen) {
            poly(&c, [P(194, 286), P(200, 250), P(300, 250), P(306, 286)], Color(hex: 0x5A3A20))
            box(&c, R(200, 258, 100, 24), Color(hex: 0x2A1A0E), 2)
            box(&c, R(194, 286, 112, 50), Color(hex: 0x4A2F1A), 5)
            box(&c, R(200, 286, 100, 8), Color(hex: 0x0C0806))
        } else {
            box(&c, R(194, 286, 112, 50), Color(hex: 0x4A2F1A), 5)
            box(&c, R(192, 266, 116, 26), Color(hex: 0x5A3A20), 9)
            box(&c, R(244, 284, 12, 14), Color(hex: 0xD9B654), 2)
        }
        box(&c, R(214, 266, 6, 70), Color(hex: 0x2A1A0E).opacity(g.flag(.trunkOpen) ? 0 : 1))
        box(&c, R(280, 266, 6, 70), Color(hex: 0x2A1A0E).opacity(g.flag(.trunkOpen) ? 0 : 1))
        c.draw(Text(verbatim: "I.V.").font(.system(size: 9, weight: .bold, design: .serif)).foregroundColor(Color(hex: 0xD9B654)),
               at: P(250, 318))

        lantern(&c, t)
    }

    private static func stair(_ c: inout GraphicsContext, _ g: DRGame, _ t: Double) {
        box(&c, R(0, 0, 360, 400), Color(hex: 0x0C0A09))
        poly(&c, [P(0, 0), P(120, 0), P(60, 400), P(0, 400)], Color(hex: 0x24201D))
        poly(&c, [P(360, 0), P(240, 0), P(300, 400), P(360, 400)], Color(hex: 0x24201D))
        c.fill(arch(R(128, 10, 104, 150)), with: .color(Color(hex: 0x050404)))
        glow(&c, P(180, 60), 70, Color(hex: 0xF2B441).opacity(0.16 + sin(t * 2) * 0.03))

        for i in 0..<7 {
            let w = 300 - CGFloat(i) * 30
            let y = 352 - CGFloat(i) * 38
            let light = 0.9 - Double(i) * 0.09
            box(&c, R(180 - w / 2, y, w, 38), Color(hex: 0x3A3431).opacity(light))
            box(&c, R(180 - w / 2, y, w, 5), Color(hex: 0x6A605A).opacity(light))
        }

        // urmele de pași
        let prints: [(CGFloat, CGFloat)] = [(168, 330), (200, 318), (176, 292), (204, 304)]
        for p in prints {
            oval(&c, R(p.0, p.1, 9, 16), Color(hex: 0x0C0A09).opacity(0.75))
            oval(&c, R(p.0 + 2, p.1 + 18, 5, 5), Color(hex: 0x0C0A09).opacity(0.75))
        }

        // lumânarea
        let flick = CGFloat(sin(t * 9) * 1.5)
        glow(&c, P(95, 252), 90 + flick * 4, Color(hex: 0xF2B441).opacity(0.38))
        box(&c, R(90, 262, 10, 26), Color(hex: 0xE6DCC0), 2)
        oval(&c, R(86, 286, 18, 6), Color(hex: 0xCFC8BE))
        oval(&c, R(91 + flick * 0.4, 246 - flick, 8, 16), Color(hex: 0xFFD27A))
        oval(&c, R(93, 252, 4, 8), Color(hex: 0xFFF4D6))

        // ceasul de buzunar
        glow(&c, P(236, 216), 22, Color(hex: 0xF2D27A).opacity(0.25 + sin(t * 4) * 0.1))
        line(&c, P(236, 208), P(256, 200), Color(hex: 0xB9973F), 1.5)
        oval(&c, R(226, 206, 20, 20), Color(hex: 0xD9B654))
        oval(&c, R(229, 209, 14, 14), Color(hex: 0xF4EAD0))
        line(&c, P(236, 216), P(236, 211), Color(hex: 0x1A1410), 1.2)
        line(&c, P(236, 216), P(240, 217), Color(hex: 0x1A1410), 1.2)

        c.fill(Path(R(0, 0, 360, 400)),
               with: .radialGradient(Gradient(colors: [.clear, .black.opacity(0.7)]), center: P(150, 260), startRadius: 90, endRadius: 320))
    }
}
