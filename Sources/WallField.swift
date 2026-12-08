import SwiftUI

// MARK: - Terenul

struct WallField: View {
    @ObservedObject var model: WallGameModel

    var body: some View {
        GeometryReader { geo in
            let u = geo.size.width / WallEngine.width
            Canvas { ctx, size in
                draw(&ctx, size: size, u: u)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard model.phase == .aiming else { return }
                        model.aim = model.engine.angle(toward: Double(v.location.x / u), Double(v.location.y / u))
                    }
                    .onEnded { _ in model.shoot() }
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .accessibilityLabel(L("wb.title"))
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, u: CGFloat) {
        let e = model.engine
        _ = model.frame

        // gazonul, în dungi
        let stripes = WallEngine.rows + 1
        for i in 0..<stripes {
            let rect = CGRect(x: 0, y: CGFloat(i) * size.height / CGFloat(stripes),
                              width: size.width, height: size.height / CGFloat(stripes) + 1)
            ctx.fill(Path(rect), with: .color(i % 2 == 0 ? Color(hex: 0x0E3B2A) : Color(hex: 0x0B3325)))
        }
        // cercul de la centru
        let centre = CGPoint(x: size.width / 2, y: size.height * 0.45)
        ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - 1.3 * u, y: centre.y - 1.3 * u, width: 2.6 * u, height: 2.6 * u)),
                   with: .color(.white.opacity(0.06)), lineWidth: 2)

        // linia pe care zidul nu are voie să o atingă
        var danger = Path()
        let dy = CGFloat(WallEngine.rows - 1) * u
        danger.move(to: CGPoint(x: 0, y: dy))
        danger.addLine(to: CGPoint(x: size.width, y: dy))
        ctx.stroke(danger, with: .color(Theme.red.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))

        // zidul
        let peak = max(1, e.blocks.map(\.maxHp).max() ?? 1)
        for b in e.blocks {
            let inset = 0.05 * u
            let rect = CGRect(x: CGFloat(b.col) * u + inset, y: CGFloat(b.row) * u + inset,
                              width: u - 2 * inset, height: u - 2 * inset)
            switch b.kind {
            case .extraBall:
                let c = CGPoint(x: rect.midX, y: rect.midY)
                let rr = 0.27 * u
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                           with: .color(Theme.gold), lineWidth: 2.5)
                ctx.draw(Text(verbatim: "+1").font(.system(size: 0.26 * u, weight: .heavy)).foregroundColor(Theme.gold), at: c)
            case .brick, .keeper:
                let flash = e.time - b.hitAt < 0.07
                let path = Path(roundedRect: rect, cornerRadius: 0.16 * u, style: .continuous)
                let color: Color = b.kind == .keeper ? Theme.gold : WallPalette.brick(Double(b.hp) / Double(peak))
                ctx.fill(path, with: .color(flash ? .white : color))
                ctx.stroke(path, with: .color(.white.opacity(0.22)), lineWidth: 1)
                ctx.draw(Text(verbatim: "\(b.hp)")
                    .font(.system(size: (b.hp > 99 ? 0.30 : 0.38) * u, weight: .heavy, design: .rounded))
                    .foregroundColor(b.kind == .keeper || flash ? Color.black : Color.white),
                         at: CGPoint(x: rect.midX, y: rect.midY))
            }
        }

        // cărămizi sparte: un inel care se stinge
        for s in e.bursts {
            let t = CGFloat(min(1, max(0, (e.time - s.at) / 0.5)))
            let rr = (0.25 + 0.55 * t) * u
            ctx.stroke(Path(ellipseIn: CGRect(x: CGFloat(s.x) * u - rr, y: CGFloat(s.y) * u - rr, width: rr * 2, height: rr * 2)),
                       with: .color((s.gold ? Theme.gold : Color.white).opacity(Double(1 - t) * 0.8)), lineWidth: 3 * (1 - t) + 1)
        }

        let r = CGFloat(WallEngine.radius) * u
        let home = CGPoint(x: CGFloat(e.launcherX) * u, y: CGFloat(WallEngine.launchY) * u - r)

        // linia de țintire, cu o ricoșare din perete
        if e.phase == .aiming, let a = model.aim {
            var x = e.launcherX, y = WallEngine.launchY - WallEngine.radius
            var vx = cos(a), vy = -sin(a)
            let stepLen = 0.32
            for i in 0..<22 {
                x += vx * stepLen
                y += vy * stepLen
                if x < WallEngine.radius { x = WallEngine.radius; vx = abs(vx) }
                if x > WallEngine.width - WallEngine.radius { x = WallEngine.width - WallEngine.radius; vx = -abs(vx) }
                if y < WallEngine.radius { y = WallEngine.radius; vy = abs(vy) }
                let dot = (0.07 - 0.002 * CGFloat(i)) * u
                ctx.fill(Path(ellipseIn: CGRect(x: CGFloat(x) * u - dot, y: CGFloat(y) * u - dot, width: dot * 2, height: dot * 2)),
                         with: .color(.white.opacity(0.85 - 0.03 * Double(i))))
            }
        }

        // mingile în zbor
        for b in e.balls where b.active {
            ball(&ctx, at: CGPoint(x: CGFloat(b.x) * u, y: CGFloat(b.y) * u), r: r)
        }
        // mingea de pe linia de lansare
        if e.phase == .aiming || e.toLaunch > 0 {
            ball(&ctx, at: home, r: r)
            let n = e.phase == .aiming ? e.ballCount : e.toLaunch
            ctx.draw(Text(verbatim: "×\(n)").font(.system(size: 0.26 * u, weight: .heavy)).foregroundColor(.white.opacity(0.9)),
                     at: CGPoint(x: min(size.width - 0.45 * u, max(0.45 * u, home.x)), y: home.y + r + 0.22 * u))
        }
    }

    private func ball(_ ctx: inout GraphicsContext, at p: CGPoint, r: CGFloat) {
        let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .color(.white))
        ctx.stroke(Path(ellipseIn: rect), with: .color(.black.opacity(0.35)), lineWidth: 1)
        let k = r * 0.42
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - k, y: p.y - k, width: k * 2, height: k * 2)), with: .color(Color(hex: 0x1B1B22)))
    }
}
