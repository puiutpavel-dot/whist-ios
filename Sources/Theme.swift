import SwiftUI
import UIKit

/// Culorile și stilurile aplicației: fundal de noapte cu lumină verde de stadion, butoane-pastilă turcoaz,
/// titluri condensate foarte groase, etichete aurii.
enum Theme {
    static let bg        = Color(hex: 0x0A0D0C)
    static let surface   = Color(hex: 0x161B19)
    static let raised    = Color(hex: 0x1F2623)
    static let soft      = Color(hex: 0x27302C)
    static let line      = Color(hex: 0x2E3833)
    static let ink       = Color.white
    static let muted     = Color(hex: 0x9AA8A1)

    static let primary   = Color(hex: 0x02BD9C)   // turcoaz: acțiunea principală
    static let onPrimary = Color.black
    static let pitch     = Color(hex: 0x1E8F5A)   // verde de gazon: identitatea aplicației
    static let red       = Color(hex: 0xFF4D5E)
    static let gold      = Color(hex: 0xF5B92E)

    static let wall = Color(hex: 0x2FB36B)
    /// Cartonașul mare din ecranul principal: verde de gazon, spre albastru de noapte.
    static let wallGradient = [Color(hex: 0x1E8F5A), Color(hex: 0x0E4A4A), Color(hex: 0x06131F)]

    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    /// Titluri: condensat, foarte gros (stil „afiș”).
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black, design: .default).width(.compressed)
    }

    static var backdrop: some View {
        ZStack {
            bg
            RadialGradient(colors: [pitch.opacity(0.30), .clear], center: .top, startRadius: 0, endRadius: 520)
        }
        .ignoresSafeArea()
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

struct PanelStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1))
            )
    }
}

extension View {
    func panel(padding: CGFloat = 16) -> some View { modifier(PanelStyle(padding: padding)) }
}

/// Buton principal: pastilă turcoaz, text negru.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(17, .bold))
            .foregroundStyle(Theme.onPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Capsule().fill(Theme.primary))
            .shadow(color: Theme.primary.opacity(0.35), radius: 12, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

/// Buton secundar: pastilă albă, text negru.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(17, .bold))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Capsule().fill(Color.white))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25), value: configuration.isPressed)
    }
}

struct IconButton: View {
    let system: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 42, height: 42)
                .background(Circle().fill(Theme.raised))
                .overlay(Circle().strokeBorder(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// Etichetă aurie mică, ca un „tag”.
struct GoldTag: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .heavy))
            .foregroundStyle(Color.black)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(Theme.gold))
    }
}

/// Ecran de reguli din perechi (titlu, text).
struct RulesSheet: View {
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
        .preferredColorScheme(.dark)
    }
}

/// Bara de sus a unui meci: închide, titlu pe două rânduri, reguli.
struct TopBar: View {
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
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(subtitle).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer()
            IconButton(system: "book.closed", action: onRules).accessibilityLabel(L("w.menu.rules"))
        }
        .padding(.top, 4)
    }
}

@MainActor
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
