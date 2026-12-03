import SwiftUI

// MARK: Insigne (tinute in aplicatie)

enum GGBadge: String, CaseIterable {
    case first, streak3, streak5, step5, step10, million

    var icon: String {
        switch self {
        case .first: return "soccerball"
        case .streak3: return "flame.fill"
        case .streak5: return "bolt.fill"
        case .step5: return "lock.shield.fill"
        case .step10: return "star.fill"
        case .million: return "trophy.fill"
        }
    }

    var name: String { GL("badge.\(rawValue)") }

    /// Insignele meritate dupa starea curenta a jucatorului.
    static func earned(by player: LocalProgress) -> Set<String> {
        var earned = Set<String>()
        let decided = player.history.filter { $0.outcome != "void" }
        var streak = 0
        for item in decided {
            if item.outcome == "correct" { streak += 1 } else { break }
        }
        if decided.contains(where: { $0.outcome == "correct" }) { earned.insert(GGBadge.first.rawValue) }
        if streak >= 3 { earned.insert(GGBadge.streak3.rawValue) }
        if streak >= 5 { earned.insert(GGBadge.streak5.rawValue) }
        if player.level >= 5 || player.millions > 0 { earned.insert(GGBadge.step5.rawValue) }
        if player.level >= 10 || player.millions > 0 { earned.insert(GGBadge.step10.rawValue) }
        if player.millions > 0 { earned.insert(GGBadge.million.rawValue) }
        return earned
    }
}

struct BadgesCard: View {
    let earned: Set<String>

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(icon: "rosette", text: GL("badge.title"))

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(GGBadge.allCases, id: \.self) { badge in
                    let has = earned.contains(badge.rawValue)
                    VStack(spacing: 6) {
                        Image(systemName: has ? badge.icon : "lock.fill")
                            .font(.title2)
                            .foregroundStyle(has ? Color.black.opacity(0.85) : Color.white.opacity(0.4))
                            .frame(width: 54, height: 54)
                            .background(has ? AnyShapeStyle(GGTheme.goldGradient) : AnyShapeStyle(Color.white.opacity(0.08)),
                                        in: Circle())
                            .overlay(Circle().stroke(GGTheme.gold.opacity(has ? 1 : 0.25), lineWidth: 1))
                            .shadow(color: has ? GGTheme.gold.opacity(0.55) : Color.clear, radius: 8, x: 0, y: 0)
                        Text(badge.name)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.white.opacity(has ? 0.95 : 0.5))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
