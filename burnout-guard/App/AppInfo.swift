import Foundation

/// Which app this build is. The NURSE compilation condition is set only by the
/// NurseBurnoutGuard target; everything else is shared with Burnout Guard.
enum AppInfo {
    /// Call first thing at launch, before anything reads content.
    static func configureEdition() {
        #if NURSE
        Edition.current = .nurse
        #else
        Edition.current = .general
        #endif
    }

    static var isNurse: Bool { Edition.current == .nurse }
    static var name: String { isNurse ? "Nurse Burnout Guard" : "Burnout Guard" }
}
