import SwiftUI

/// Nurse Burnout Guard's illustrations (Assets.xcassets/Illus*.imageset; the SVG sources
/// are in art/nurse). Burnout Guard shows none.
enum Illustration: CaseIterable {
    case welcome, nightShift, breakTime, unwind, team, map

    var assetName: String {
        switch self {
        case .welcome: return "IllusWelcome"
        case .nightShift: return "IllusNightShift"
        case .breakTime: return "IllusBreak"
        case .unwind: return "IllusUnwind"
        case .team: return "IllusTeam"
        case .map: return "IllusMap"
        }
    }

    /// Today's header: the night-shift art after a night shift or in the evening and
    /// night (19:00 to 06:59), otherwise the welcome art.
    static func today(latestShift: ShiftType?, hour: Int) -> Illustration {
        let afterNight: Bool = latestShift == .night
        let nightHours: Bool = hour >= 19 || hour < 7
        return (afterNight || nightHours) ? .nightShift : .welcome
    }
}

/// A decorative banner as wide as its container. Nurse Burnout Guard only, hidden
/// from VoiceOver, and left out at accessibility text sizes so it never pushes the
/// screen's words away.
struct NurseIllustration: View {
    let kind: Illustration
    var maxHeight: CGFloat = 170

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// True when the art is drawn: the nurse app, below the accessibility text sizes.
    static func isShown(_ size: DynamicTypeSize) -> Bool {
        AppInfo.isNurse && size < .accessibility1
    }

    var body: some View {
        if NurseIllustration.isShown(dynamicTypeSize) {
            Image(kind.assetName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: maxHeight)
                .accessibilityHidden(true)
        } else {
            EmptyView()
        }
    }
}
