import SwiftUI
import UIKit

/// Nurse app: the five tabs, each with one job and one colour (docs/NURSE-NAV.md §1).
enum NurseSection: Hashable, CaseIterable {
    case today, plan, sleep, insights, learn
}

enum Theme {
    // Burnout Guard keeps its calm teal. Shiftbloom has its own warmer palette:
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

    // Nurse app: each tab's tint (header band, tiles) and ink (eyebrows, the selected tab,
    // tile icons and titles), light / dark (docs/NURSE-NAV.md §1). Every ink is at least
    // 5.2:1 on its tint and on the page. Not used by Burnout Guard.
    private static let sectionTints: [NurseSection: Color] = [
        .today: hex(0xFDEBDD, 0x3A2419),
        .plan: hex(0xF7E3EC, 0x3A1F2E),
        .sleep: hex(0xE8E5F6, 0x262340),
        .insights: hex(0xDDF0EC, 0x17302C),
        .learn: hex(0xFBF0D5, 0x332A14)
    ]
    private static let sectionInks: [NurseSection: Color] = [
        .today: hex(0xA3461F, 0xF2B38C),
        .plan: hex(0x8E3B66, 0xEFA6C8),
        .sleep: hex(0x54458F, 0xC3B8F2),
        .insights: hex(0x22695F, 0x8FD3C6),
        .learn: hex(0x7A5C0E, 0xE8C877)
    ]

    /// A section's soft background colour.
    static func tint(_ section: NurseSection) -> Color {
        sectionTints[section] ?? background
    }

    /// A section's strong colour for small headings, icons and the selected tab.
    static func ink(_ section: NurseSection) -> Color {
        sectionInks[section] ?? accent
    }

    /// The secondary text colour for UIKit (the tab bar's unselected items).
    static var uiSecondaryText: UIColor {
        UIColor { traits in
            let dark: Bool = traits.userInterfaceStyle == .dark
            return isNurse ? uiHex(dark ? 0xC5B4BE : 0x6E5C67) : UIColor.secondaryLabel
        }
    }

    private static func uiHex(_ v: Int) -> UIColor {
        UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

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

/// A fixed-width column for a row's leading icon that grows with Dynamic Type, so a large
/// symbol never overlaps the text beside it.
struct IconColumn: ViewModifier {
    @ScaledMetric private var width: CGFloat

    init(width: CGFloat) {
        _width = ScaledMetric(wrappedValue: width, relativeTo: .body)
    }

    func body(content: Content) -> some View {
        content.frame(width: width)
    }
}

/// Segmented at standard text sizes; a menu at accessibility sizes, where segments get cut off.
struct AdaptivePickerStyle: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else {
            content.pickerStyle(.segmented)
        }
    }
}

extension View {
    func card() -> some View { modifier(Card()) }

    func iconColumn(_ width: CGFloat = 28) -> some View { modifier(IconColumn(width: width)) }

    func adaptivePickerStyle() -> some View { modifier(AdaptivePickerStyle()) }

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
            .foregroundStyle(Theme.secondaryText)
    }
}

struct SupportResources: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Need more support?")
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("If things feel like more than a rough patch, consider talking with your own clinician or your workplace's employee assistance program. If you are in crisis or thinking about harming yourself, call or text 988 in the US, or contact your local emergency number.")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}
