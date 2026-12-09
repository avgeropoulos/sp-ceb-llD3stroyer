import Foundation

// The widget's own copy of the file the nurse app writes (Sources/BurnoutGuardCore/NextShiftWidgetData.swift,
// docs/SHIFTBLOOM-POLISH.md part 2). The widget does not compile the core; keep these keys, the
// file name and the wording in step with NextShiftWidgetData and NextShiftWidgetText there.

struct WidgetShift: Codable, Equatable {
    /// "day", "evening" or "night".
    let kind: String
    let start: Date
    let sleepStart: Date
    let sleepEnd: Date
    let lastCaffeine: Date

    /// The kind's label, as in the app: "Day", "Evening" or "Night".
    var kindLabel: String {
        switch kind {
        case "day": return "Day"
        case "evening": return "Evening"
        default: return "Night"
        }
    }
}

struct NextShiftWidgetFile: Codable, Equatable {
    static let appGroup = "group.com.burnoutguard.nurse"
    static let fileName = "next-shift-widget.json"

    var version: Int
    var hasAccess: Bool
    var shifts: [WidgetShift]

    static let empty = NextShiftWidgetFile(version: 1, hasAccess: false, shifts: [])

    /// The file in the shared container, or `empty` when there is none yet (or it can't be read).
    static func load() -> NextShiftWidgetFile {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup),
              let data = try? Data(contentsOf: folder.appendingPathComponent(fileName)) else { return empty }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(NextShiftWidgetFile.self, from: data)) ?? empty
    }

    /// The first shift that has not started at `date`. None without access.
    func next(at date: Date) -> WidgetShift? {
        guard hasAccess else { return nil }
        return shifts.first { $0.start > date }
    }

    /// The next shift's start, or 6 hours on, whichever is first.
    func reloadDate(after now: Date) -> Date {
        let sixHours: Date = now.addingTimeInterval(6 * 3600)
        guard let next = next(at: now) else { return sixHours }
        return min(next.start, sixHours)
    }
}

/// The widget's words, as NextShiftWidgetText in the core and the Android widget.
struct NextShiftText: Equatable {
    let title: String
    let headline: String
    /// Sleep, then last caffeine.
    let lines: [String]
    let accessibilityLabel: String

    var isEmpty: Bool { title == headline }

    static let addShifts = NextShiftText(
        title: "Add your shifts", headline: "Add your shifts", lines: ["Plan sleep around every shift."],
        accessibilityLabel: "Add your shifts. Plan sleep around every shift.")

    init(title: String, headline: String, lines: [String], accessibilityLabel: String) {
        self.title = title
        self.headline = headline
        self.lines = lines
        self.accessibilityLabel = accessibilityLabel
    }

    init(_ shift: WidgetShift?) {
        guard let shift else {
            self = .addShifts
            return
        }
        func time(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }
        let kind: String = shift.kindLabel
        let short: String = shift.start.formatted(.dateTime.weekday(.abbreviated))
        let long: String = shift.start.formatted(.dateTime.weekday(.wide))
        let start: String = time(shift.start)
        let sleep: String = "Sleep \(time(shift.sleepStart)) to \(time(shift.sleepEnd))"
        let caffeine: String = "Last caffeine \(time(shift.lastCaffeine))"
        self.init(title: "Next shift",
                  headline: "\(kind), \(short) \(start)",
                  lines: [sleep, caffeine],
                  accessibilityLabel: "Next shift: \(kind), \(long) \(start). \(sleep). \(caffeine).")
    }
}
