import SwiftUI
import QuartzCore

// MARK: - Culori, nume, steaguri

enum WallText {
    /// Echipele fără cod de țară actual au nume propriu în texte (wb.team.<cod>).
    private static let special: Set<String> = ["ENG", "SCO", "WAL", "NIR", "FRG", "GDR", "TCH", "URS", "YUG", "ZAI", "DEI", "SCG"]

    /// Numele echipei în limba telefonului. Țările actuale vin din sistem; echipele istorice au text propriu.
    static func team(_ code: String) -> String {
        if special.contains(code) { return L("wb.team.\(code.lowercased())") }
        return Locale.current.localizedString(forRegionCode: code) ?? code
    }

    /// Steagul ca emoji, sau nil pentru echipele care nu au unul (se desenează o emblemă cu inițiale).
    static func flag(_ code: String) -> String? {
        switch code {
        case "ENG": return "🏴󠁧󠁢󠁥󠁮󠁧󠁿"
        case "SCO": return "🏴󠁧󠁢󠁳󠁣󠁴󠁿"
        case "WAL": return "🏴󠁧󠁢󠁷󠁬󠁳󠁿"
        case "FRG": return "🇩🇪"
        default:
            guard code.count == 2 else { return nil }
            var s = ""
            for u in code.uppercased().unicodeScalars {
                guard let r = UnicodeScalar(127_397 + u.value) else { return nil }
                s.unicodeScalars.append(r)
            }
            return s
        }
    }

    static func hosts(_ e: WallEdition) -> String {
        e.hosts.map(team).joined(separator: " · ")
    }

    static func hostFlags(_ e: WallEdition) -> String {
        e.hosts.compactMap(flag).joined(separator: " ")
    }

    /// „Grupa A”, „Sferturi”, „Finala” …
    static func stage(_ m: WallMatch) -> String {
        let name: String
        switch m.stage {
        case .group: name = m.group.isEmpty ? L("wb.stage.groups") : L("wb.stage.g", m.group)
        case .secondGroup: name = m.group.isEmpty ? L("wb.stage.g2s") : L("wb.stage.g2", m.group)
        case .finalRound: name = L("wb.stage.fr")
        case .r32: name = L("wb.stage.r32")
        case .r16: name = L("wb.stage.r16")
        case .quarter: name = L("wb.stage.qf")
        case .semi: name = L("wb.stage.sf")
        case .third: name = L("wb.stage.p3")
        case .final: name = L("wb.stage.f")
        }
        return m.replay ? L("wb.stage.replay", name) : name
    }

    /// Titlul secțiunii din lista de meciuri (faza, fără litera grupei).
    static func section(_ m: WallMatch) -> String {
        switch m.stage {
        case .group: return L("wb.stage.groups")
        case .secondGroup: return L("wb.stage.g2s")
        default: return stage(m)
        }
    }

    /// „Diego Maradona”, „Nume (pen.)”, „Nume (autogol)”. Dacă sursa nu are numele, rămâne echipa.
    static func scorer(_ g: WallMatch.Goal, in m: WallMatch) -> String {
        let name = g.scorer.isEmpty ? team(g.home ? m.home : m.away) : g.scorer
        if g.ownGoal { return L("wb.goal.og", name) }
        if g.penalty { return L("wb.goal.pen", name) }
        return name
    }

    /// „după prelungiri” / „4–2 la loviturile de departajare”, dacă e cazul.
    static func note(_ m: WallMatch) -> String? {
        switch m.extra {
        case 1: return L("wb.fact.aet")
        case 2: return L("wb.fact.pens", "\(m.homePens)–\(m.awayPens)")
        default: return nil
        }
    }
}

/// Steagul unei echipe, rotund. Echipele fără steag emoji primesc o emblemă cu codul lor.
struct WallFlag: View {
    let code: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hex: 0x2A2A36), Color(hex: 0x15151C)], startPoint: .top, endPoint: .bottom))
            if let flag = WallText.flag(code) {
                Text(verbatim: flag).font(.system(size: size * 1.5)).fixedSize()
            } else {
                Text(verbatim: code).font(.system(size: size * 0.3, weight: .heavy, design: .rounded)).foregroundStyle(Theme.gold)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: max(1, size * 0.04)))
        .shadow(color: .black.opacity(0.35), radius: size * 0.08, y: size * 0.04)
        .accessibilityHidden(true)
    }
}

/// Tabela de marcaj: echipele cu steaguri, scorul și minutul la care a ajuns meciul.
struct WallScoreboard: View {
    let match: WallMatch
    let home: Int
    let away: Int
    /// nil = meci terminat (se arată nota de final în locul minutului).
    let minute: Int?
    var compact = false

    private var flagSize: CGFloat { compact ? 38 : 46 }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            side(match.home)
            VStack(spacing: 4) {
                HStack(spacing: 10) {
                    Text(verbatim: "\(home)").contentTransition(.numericText())
                    Text(verbatim: "–").foregroundStyle(Theme.muted)
                    Text(verbatim: "\(away)").contentTransition(.numericText())
                }
                .font(Theme.display(compact ? 36 : 42)).foregroundStyle(Theme.ink)
                .monospacedDigit()
                if let minute {
                    Text(verbatim: "\(minute)'").font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                        .contentTransition(.numericText())
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.line)
                            Capsule().fill(Theme.gold)
                                .frame(width: geo.size.width * CGFloat(minute) / CGFloat(max(1, match.duration)))
                        }
                    }
                    .frame(width: 84, height: 4)
                } else {
                    Text(WallText.note(match) ?? L("wb.fulltime"))
                        .font(Theme.font(12, .bold)).foregroundStyle(Theme.gold)
                        .multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.7)
                }
            }
            .frame(minWidth: 96)
            .animation(.spring(response: 0.35), value: home + away)
            side(match.away)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(WallText.team(match.home)) \(home) – \(away) \(WallText.team(match.away))"))
    }

    private func side(_ code: String) -> some View {
        VStack(spacing: 6) {
            WallFlag(code: code, size: flagSize)
            Text(WallText.team(code)).font(Theme.font(compact ? 12 : 13, .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(height: compact ? 30 : 32, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }
}

struct WallStars: View {
    let count: Int
    var size: CGFloat = 14
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < count ? Theme.gold : Theme.muted.opacity(0.6))
            }
        }
    }
}

/// Desenul din meniu: o bucată de zid cu numere și o minge.
struct WallArt: View {
    var cell: CGFloat = 26
    private let rows: [[Int]] = [[7, 0, 12, 9], [0, 5, 8, 0], [3, 0, 0, 6]]

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 3) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, hp in
                        RoundedRectangle(cornerRadius: cell * 0.22, style: .continuous)
                            .fill(hp == 0 ? Color.clear : WallPalette.brick(Double(hp) / 12))
                            .frame(width: cell, height: cell)
                            .overlay {
                                if hp > 0 {
                                    Text(verbatim: "\(hp)").font(.system(size: cell * 0.42, weight: .heavy)).foregroundStyle(.white)
                                }
                            }
                    }
                }
            }
            // mingea, pe rândul de sub zid
            Image(systemName: "soccerball")
                .font(.system(size: cell * 0.8, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                .frame(width: cell, height: cell)
                .padding(.trailing, cell + 3)
        }
        .rotationEffect(.degrees(-6))
    }
}

enum WallPalette {
    /// Culoarea unei cărămizi după cât de „grea” e (0 = aproape spartă, 1 = cea mai tare din zid).
    static func brick(_ t: Double) -> Color {
        let stops: [(Double, Double, Double)] = [
            (0.13, 0.72, 0.62),   // turcoaz
            (0.24, 0.55, 0.92),   // albastru
            (0.56, 0.40, 0.93),   // violet
            (0.93, 0.33, 0.45),   // roșu
        ]
        let x = min(0.999, max(0, t)) * Double(stops.count - 1)
        let i = Int(x)
        let f = x - Double(i)
        let a = stops[i], b = stops[i + 1]
        return Color(red: a.0 + (b.0 - a.0) * f, green: a.1 + (b.1 - a.1) * f, blue: a.2 + (b.2 - a.2) * f)
    }
}
