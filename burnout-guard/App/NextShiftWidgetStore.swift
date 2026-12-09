import Foundation
#if NURSE && canImport(WidgetKit)
import WidgetKit
#endif

/// Nurse app only (docs/SHIFTBLOOM-POLISH.md part 2): writes the Next shift widget's small file to the
/// App Group container shared with the ShiftbloomWidget extension, then asks WidgetKit to reload.
/// The file holds the upcoming shifts' times and whether there is access, nothing else. Burnout Guard
/// has no App Group and no widget, so this does nothing there.
enum NextShiftWidgetStore {
    static func write(_ data: NextShiftWidgetData) {
        #if NURSE && canImport(WidgetKit)
        guard let folder = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: NextShiftWidgetData.appGroup),
              let bytes = try? data.encoded() else { return }
        let url = folder.appendingPathComponent(NextShiftWidgetData.fileName)
        // Same file as before: no reload, so the widget's daily budget is kept.
        if (try? Data(contentsOf: url)) == bytes { return }
        do {
            // Readable after the first unlock, so the widget can refresh while the phone is locked.
            try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            return
        }
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
