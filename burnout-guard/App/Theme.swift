import SwiftUI
import UIKit

enum Theme {
    static let accent = dynamic(light: (0.16, 0.45, 0.42), dark: (0.45, 0.78, 0.72))
    static let background = dynamic(light: (0.97, 0.97, 0.95), dark: (0.07, 0.08, 0.09))
    static let card = dynamic(light: (1.0, 1.0, 1.0), dark: (0.13, 0.14, 0.16))
    static let warm = dynamic(light: (0.80, 0.47, 0.25), dark: (0.93, 0.66, 0.45))

    private static func dynamic(light: (Double, Double, Double), dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

struct Card: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(Card()) }

    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(Theme.background)
            .background(Theme.accent.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Standing reminder that the app is education, not care.
struct WellnessDisclaimer: View {
    var body: some View {
        Text("\(AppInfo.name) offers general wellness education. It is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. For medical advice, diagnosis, or treatment, talk with a healthcare professional.")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}

struct SupportResources: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Need more support?")
                .font(.subheadline.weight(.semibold))
            Text("If things feel like more than a rough patch, consider talking with your own clinician or your workplace's employee assistance program. If you are in crisis or thinking about harming yourself, call or text 988 in the US, or contact your local emergency number.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
