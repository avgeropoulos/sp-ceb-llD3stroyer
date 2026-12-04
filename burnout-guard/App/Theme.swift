import SwiftUI
import UIKit

enum Theme {
    // Burnout Guard keeps its calm teal. Nurse Burnout Guard has its own warmer palette:
    // deep berry for actions, apricot for warnings, a blush-ivory page and plum-tinted
    // text, with soft rose on dark plum at night. Every text colour is at least 4.5:1
    // against both the page and the cards (docs/PRODUCT-nurse.md "Identity").
    static let accent = edition(general: ((0.16, 0.45, 0.42), (0.45, 0.78, 0.72)),
                                nurse: (0x8E3B66, 0xEFA6C8))
    static let background = edition(general: ((0.97, 0.97, 0.95), (0.07, 0.08, 0.09)),
                                    nurse: (0xFBF5F3, 0x19131A))
    static let card = edition(general: ((1.0, 1.0, 1.0), (0.13, 0.14, 0.16)),
                              nurse: (0xFFFFFF, 0x261D27))
    static let warm = edition(general: ((0.80, 0.47, 0.25), (0.93, 0.66, 0.45)),
                              nurse: (0xB4532A, 0xF2B38C))
    /// Body text: the system label colour in Burnout Guard, plum-black in the nurse app.
    static let text = isNurse ? hex(0x2B1F27, 0xF7EFF3) : Color.primary
    static let secondaryText = isNurse ? hex(0x6E5C67, 0xC5B4BE) : Color.secondary
    /// Rounded type for the nurse app: softer, and just as legible at every Dynamic Type size.
    static let fontDesign: Font.Design = isNurse ? .rounded : .default

    private typealias RGB = (Double, Double, Double)

    // The compile flag, not Edition.current, so a colour read before configureEdition() is right.
    #if NURSE
    private static let isNurse = true
    #else
    private static let isNurse = false
    #endif

    private static func edition(general: (RGB, RGB), nurse: (Int, Int)) -> Color {
        isNurse ? hex(nurse.0, nurse.1) : dynamic(light: general.0, dark: general.1)
    }

    private static func hex(_ light: Int, _ dark: Int) -> Color {
        func rgb(_ v: Int) -> RGB {
            (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        }
        return dynamic(light: rgb(light), dark: rgb(dark))
    }

    private static func dynamic(light: RGB, dark: RGB) -> Color {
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
