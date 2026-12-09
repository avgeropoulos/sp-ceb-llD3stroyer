import Foundation

// Shiftbloom's iOS "Next shift" widget (docs/SHIFTBLOOM-POLISH.md part 2). The nurse app writes
// this small JSON file to the shared App Group container whenever the roster, the planner's
// commute or the access changes; the widget extension only reads it, with its own small
// Codable copy of these fields (Widget/NextShiftWidgetFile.swift), so it does not compile the
// whole core. Keep the keys and the wording below in step with that copy and with the Android
// widget (android/.../widget/NextShiftWidget.kt).

/// One upcoming shift with its plan's times, already worked out on this phone's clock.
public struct NextShiftWidgetShift: Codable, Equatable, Sendable {
    public let kind: ShiftSleepKind
    public let start: Date
    public let sleepStart: Date
    public let sleepEnd: Date
    public let lastCaffeine: Date

    public init(kind: ShiftSleepKind, start: Date, sleepStart: Date, sleepEnd: Date, lastCaffeine: Date) {
        self.kind = kind
        self.start = start
        self.sleepStart = sleepStart
        self.sleepEnd = sleepEnd
        self.lastCaffeine = lastCaffeine
    }
}

/// The whole file. `shifts` holds every planned shift in the strip that has not started yet,
/// first one first, so the widget can move on to the following shift at the next one's start
/// without the app. It is empty without access.
public struct NextShiftWidgetData: Codable, Equatable, Sendable {
    /// The shared container both the nurse app and the widget extension can read.
    public static let appGroup = "group.com.burnoutguard.nurse"
    public static let fileName = "next-shift-widget.json"
    /// The URL the widget opens: the app on the Sleep tab.
    public static let sleepURL = "shiftbloom://sleep"
    public static let currentVersion = 1

    public var version: Int
    public var hasAccess: Bool
    public var shifts: [NextShiftWidgetShift]

    public init(version: Int = NextShiftWidgetData.currentVersion, hasAccess: Bool, shifts: [NextShiftWidgetShift]) {
        self.version = version
        self.hasAccess = hasAccess
        self.shifts = shifts
    }

    /// The file for `roster` (as saved), the planner's `commute` and the access, at `now`.
    public static func make(roster: [RosterShift], commute: Int, hasAccess: Bool, now: Date,
                            calendar: Calendar = .current) -> NextShiftWidgetData {
        guard hasAccess else { return NextShiftWidgetData(hasAccess: false, shifts: []) }
        let today = DayKey(now, calendar: calendar)
        let result: ShiftScheduleResult = ShiftSchedule.schedule(
            ShiftRoster.scheduled(roster, today: today, commute: commute))
        let shifts: [NextShiftWidgetShift] = result.shifts.compactMap { planned in
            func at(_ minute: Int) -> Date {
                ShiftRoster.date(ofMinute: minute, day: planned.shift.day, today: now, calendar: calendar)
            }
            let start: Date = at(planned.shift.start)
            guard start > now else { return nil }
            let plan: ShiftSleepPlan = planned.plan
            return NextShiftWidgetShift(kind: planned.shift.kind, start: start,
                                        sleepStart: at(plan.sleepStart), sleepEnd: at(plan.sleepEnd),
                                        lastCaffeine: at(plan.minute(of: .caffeineCutoff) ?? plan.sleepStart))
        }
        return NextShiftWidgetData(hasAccess: true, shifts: shifts)
    }

    /// The shift the widget shows at `date`: the first one that has not started yet.
    public func next(at date: Date) -> NextShiftWidgetShift? {
        guard hasAccess else { return nil }
        return shifts.first { $0.start > date }
    }

    /// When the widget should next ask for a timeline: the next shift's start, or 6 hours, whichever is first.
    public func reloadDate(after now: Date) -> Date {
        let sixHours: Date = now.addingTimeInterval(6 * 3600)
        guard let next = next(at: now) else { return sixHours }
        return min(next.start, sixHours)
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    public static func decoded(_ data: Data) throws -> NextShiftWidgetData {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(NextShiftWidgetData.self, from: data)
    }
}

/// The widget's words: the top line, the large line, the small lines and one label for VoiceOver.
/// Times and weekdays come in already formatted ("7:00 PM", "Tue" / "Tuesday").
public struct NextShiftWidgetText: Equatable, Sendable {
    public let title: String
    public let headline: String
    /// Sleep, then last caffeine. The small widget shows the first one only.
    public let lines: [String]
    public let accessibilityLabel: String

    public static let addShifts = NextShiftWidgetText(
        title: "Add your shifts", headline: "Add your shifts", lines: ["Plan sleep around every shift."],
        accessibilityLabel: "Add your shifts. Plan sleep around every shift.")

    public init(title: String, headline: String, lines: [String], accessibilityLabel: String) {
        self.title = title
        self.headline = headline
        self.lines = lines
        self.accessibilityLabel = accessibilityLabel
    }

    /// "Night, Tue 7:00 PM", "Sleep 8:00 AM to 3:00 PM", "Last caffeine 2:00 AM".
    public static func next(kind: ShiftSleepKind, weekdayShort: String, weekdayLong: String, start: String,
                            sleepStart: String, sleepEnd: String, lastCaffeine: String) -> NextShiftWidgetText {
        NextShiftWidgetText(
            title: "Next shift",
            headline: "\(kind.label), \(weekdayShort) \(start)",
            lines: ["Sleep \(sleepStart) to \(sleepEnd)", "Last caffeine \(lastCaffeine)"],
            accessibilityLabel: "Next shift: \(kind.label), \(weekdayLong) \(start). Sleep \(sleepStart) to \(sleepEnd). "
                + "Last caffeine \(lastCaffeine).")
    }
}
