import SwiftUI

/// Golden Goal în aplicația de cărți: un meci real pe zi, 15 trepte până la un milion de puncte virtuale.
/// Codul vine din aplicația separată „Golden Goal”; textele stau în catalogul comun, cu prefixul „gg.”.
func GL(_ key: String) -> String { L("gg." + key) }

func GL(_ key: String, _ args: CVarArg...) -> String {
    String(format: L("gg." + key), locale: Locale.current, arguments: args)
}

enum GGTheme {
    static let background = LinearGradient(
        colors: [Color(red: 0.02, green: 0.16, blue: 0.10), Color(red: 0.01, green: 0.06, blue: 0.05)],
        startPoint: .top, endPoint: .bottom)
    static let gold = Color(red: 0.96, green: 0.77, blue: 0.22)
    static let card = Color.white.opacity(0.08)
    static let cardBase = Color(red: 0.02, green: 0.11, blue: 0.08).opacity(0.92)
    static let goldLight = Color(red: 1.0, green: 0.90, blue: 0.55)
    static let goldDark = Color(red: 0.78, green: 0.55, blue: 0.10)
    static let goldGradient = LinearGradient(
        colors: [goldLight, gold, goldDark], startPoint: .top, endPoint: .bottom)
    static let correct = Color(red: 0.13, green: 0.65, blue: 0.33)
    static let wrong = Color(red: 0.80, green: 0.20, blue: 0.20)
}

func formatPoints(_ value: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    let number = formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    return GL("points.format", number)
}

extension Theme {
    /// Culorile cartonașului Golden Goal din meniul principal: verde de teren.
    static let goldenGoalGradient = [Color(hex: 0x15803D), Color(hex: 0x0B3D24), Color(hex: 0x03130C)]
}

/// Desenul din meniu: mingea de aur.
struct GoldenGoalArt: View {
    var size: CGFloat = 84
    var body: some View {
        Image(systemName: "soccerball")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(GGTheme.goldGradient)
            .shadow(color: GGTheme.gold.opacity(0.5), radius: 12)
    }
}
