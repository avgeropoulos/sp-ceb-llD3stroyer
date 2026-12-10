import Foundation

// Your calendar and milestones (docs/NURSE-CALENDAR.md), Shiftbloom only.
// tools/nurse_calendar_engine.py is the reference: `NurseCalendar.importEvents` and
// `NurseCalendar.milestones` must match evidence/golden/nurse_calendar_cases.json exactly.
// The .ics writer and the wording are here too, so they are unit-tested. Calendar event titles
// are only held in memory for the import preview; they are never stored. Nothing leaves the phone.

// MARK: - Calendar import

/// One event read from the phone's calendar, in local wall-clock time.
public struct CalendarEvent: Equatable, Sendable {
    public var title: String
    /// "YYYY-MM-DDTHH:MM" in local time.
    public var start: String
    public var end: String
    public var allDay: Bool

    public init(title: String, start: String, end: String, allDay: Bool = false) {
        self.title = title
        self.start = start
        self.end = end
        self.allDay = allDay
    }

    /// An event from dates, written as local wall-clock time in `calendar` (seconds are dropped).
    public init(title: String, start: Date, end: Date, allDay: Bool, calendar: Calendar = .current) {
        self.init(title: title, start: Self.localString(start, calendar: calendar),
                  end: Self.localString(end, calendar: calendar), allDay: allDay)
    }

    static func localString(_ date: Date, calendar: Calendar) -> String {
        let p = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return String(format: "%04d-%02d-%02dT%02d:%02d", p.year ?? 1970, p.month ?? 1, p.day ?? 1,
                      p.hour ?? 0, p.minute ?? 0)
    }
}

/// A local date and minute of the day, parsed from "YYYY-MM-DDTHH:MM" (seconds, if any, ignored).
struct LocalDateTime: Equatable {
    let day: DayKey
    let minute: Int

    init?(_ text: String) {
        let parts = text.split(separator: "T", maxSplits: 1)
        guard parts.count == 2, let day = DayKey(string: String(parts[0])) else { return nil }
        let time = parts[1].split(separator: ":").compactMap { Int($0) }
        guard time.count >= 2 else { return nil }
        self.day = day
        self.minute = time[0] * 60 + time[1]
    }

    /// Whole minutes from `other` to this time, on the wall clock.
    func minutes(since other: LocalDateTime) -> Int {
        day.days(since: other.day) * 1440 + minute - other.minute
    }
}

/// A shift found in the calendar. `title` is the event's, for the preview only.
public struct ImportedShift: Equatable, Sendable, Identifiable {
    public var date: DayKey
    public var kind: ShiftSleepKind
    public var start: Int
    public var end: Int
    public var title: String

    public var id: DayKey { date }

    public init(date: DayKey, kind: ShiftSleepKind, start: Int, end: Int, title: String = "") {
        self.date = date
        self.kind = kind
        self.start = start
        self.end = end
        self.title = title
    }

    /// The shift to save in My shifts, with the kind the user chose.
    public func rosterShift(kind chosen: ShiftSleepKind? = nil) -> RosterShift {
        RosterShift(date: date, kind: chosen ?? kind, start: start, end: end)
    }
}

/// Why an event did not become a shift.
public enum ImportSkipReason: String, Equatable, Sendable, CaseIterable {
    case allDay, tooShort, tooLong, outsideRange, sameDay, alreadyScheduled

    /// The reason under a skipped event; nil for events outside the 14 days, which are not listed.
    public var text: String? {
        switch self {
        case .allDay: return "All-day event"
        case .tooShort: return "Shorter than 4 hours"
        case .tooLong: return "Longer than 16 hours"
        case .sameDay: return "Another event that day was used"
        case .alreadyScheduled: return "You already have a shift that day"
        case .outsideRange: return nil
        }
    }
}

public struct SkippedEvent: Equatable, Sendable {
    public var title: String
    public var reason: ImportSkipReason

    public init(title: String, reason: ImportSkipReason) {
        self.title = title
        self.reason = reason
    }
}

public struct CalendarImport: Equatable, Sendable {
    public var shifts: [ImportedShift]
    public var skipped: [SkippedEvent]

    /// The skipped events listed under "Skipped {m}": every reason but outsideRange.
    public var listedSkipped: [SkippedEvent] {
        skipped.filter { $0.reason.text != nil }
    }
}

// MARK: - Milestones

public enum MilestoneID: String, CaseIterable, Sendable, Identifiable {
    case firstCheckIn, checkIns7, checkIns30, checkIns100, streak7, streak30, firstMap, mapDown5, mapDown10
    case goodThings10, goodThings50, sessions10, shiftsPlanned10, hardShiftCare

    public var id: String { rawValue }

    /// The value it is measured on and the threshold.
    var rule: (value: KeyPath<MilestoneValues, Int>, threshold: Int) {
        switch self {
        case .firstCheckIn: return (\.checkIns, 1)
        case .checkIns7: return (\.checkIns, 7)
        case .checkIns30: return (\.checkIns, 30)
        case .checkIns100: return (\.checkIns, 100)
        case .streak7: return (\.bestStreak, 7)
        case .streak30: return (\.bestStreak, 30)
        case .firstMap: return (\.mapResults, 1)
        case .mapDown5: return (\.mapDrop, 5)
        case .mapDown10: return (\.mapDrop, 10)
        case .goodThings10: return (\.goodThings, 10)
        case .goodThings50: return (\.goodThings, 50)
        case .sessions10: return (\.sessionDays, 10)
        case .shiftsPlanned10: return (\.plannedShifts, 10)
        case .hardShiftCare: return (\.hardShifts, 1)
        }
    }

    public var threshold: Int { rule.threshold }

    public var badge: String {
        switch self {
        case .firstCheckIn: return "First check-in"
        case .checkIns7: return "7 check-ins"
        case .checkIns30: return "30 check-ins"
        case .checkIns100: return "100 check-ins"
        case .streak7: return "7 check-ins in a row"
        case .streak30: return "30 check-ins in a row"
        case .firstMap: return "Burnout map"
        case .mapDown5: return "Map score down 5"
        case .mapDown10: return "Map score down 10"
        case .goodThings10: return "10 good things"
        case .goodThings50: return "50 good things"
        case .sessions10: return "10 recovery days"
        case .shiftsPlanned10: return "10 shifts planned"
        case .hardShiftCare: return "Took a moment"
        }
    }

    public var line: String {
        switch self {
        case .firstCheckIn: return "You started. That's the hardest part."
        case .checkIns7: return "A week of noticing how you are."
        case .checkIns30: return "A real habit now."
        case .checkIns100: return "100 days of looking after yourself."
        case .streak7: return "A full week without a gap."
        case .streak30: return "A month in a row. Impressive."
        case .firstMap: return "You found out where you stand."
        case .mapDown5: return "Your map score came down 5 points."
        case .mapDown10: return "Your map score came down 10 points."
        case .goodThings10: return "Ten good things noticed."
        case .goodThings50: return "Fifty good things. They add up."
        case .sessions10: return "Ten days with a recovery session."
        case .shiftsPlanned10: return "Ten shifts with a sleep plan."
        case .hardShiftCare: return "You looked after yourself after a hard shift."
        }
    }
}

/// The inputs to `milestones`, from data already on the phone.
public struct MilestoneStats: Equatable, Sendable {
    public var checkInDates: [DayKey]
    /// Burnout map scores, oldest first.
    public var mapScores: [Double]
    /// Three good things: the item count.
    public var goodThings: Int
    /// Days in the breathing log.
    public var sessionDays: Int
    /// Every saved shift in My shifts, past ones included.
    public var plannedShifts: Int
    /// Saved hard-shift entries.
    public var hardShifts: Int

    public init(checkInDates: [DayKey] = [], mapScores: [Double] = [], goodThings: Int = 0, sessionDays: Int = 0,
                plannedShifts: Int = 0, hardShifts: Int = 0) {
        self.checkInDates = checkInDates
        self.mapScores = mapScores
        self.goodThings = goodThings
        self.sessionDays = sessionDays
        self.plannedShifts = plannedShifts
        self.hardShifts = hardShifts
    }
}

public struct MilestoneValues: Equatable, Sendable {
    public var checkIns: Int
    public var bestStreak: Int
    public var mapResults: Int
    public var mapDrop: Int
    public var goodThings: Int
    public var sessionDays: Int
    public var plannedShifts: Int
    public var hardShifts: Int
}

public struct MilestoneResult: Equatable, Sendable {
    /// In table order.
    public let reached: [MilestoneID]
    /// The first not reached in table order, never hardShiftCare; nil when all are reached.
    public let next: MilestoneID?
    public let values: MilestoneValues

    /// The current value against `id`'s threshold.
    public func value(for id: MilestoneID) -> Int {
        values[keyPath: id.rule.value]
    }

    /// The "Next" line: "Next: 30 check-ins (12 of 30)", or "Next: Map score down 5 (Down 2 of 5 points)".
    public var nextText: String? {
        guard let next else { return nil }
        return NurseCalendar.nextText(next, value: value(for: next))
    }

    /// The thin bar under the "Next" line, 0...1.
    public var nextProgress: Double {
        guard let next else { return 1 }
        return min(max(Double(value(for: next)) / Double(next.threshold), 0), 1)
    }
}

// MARK: - The engine and the wording

public enum NurseCalendar {
    /// The 14 days read: today and the next 13.
    public static let importDays = 14
    static let minMinutes = 4 * 60
    static let maxMinutes = 16 * 60

    // Wording (docs/NURSE-CALENDAR.md).
    public static let importRow = "Import from your calendar"
    public static let importRowLine = "One tap each time your roster changes."
    public static let accessReason = "Shiftbloom reads your calendar only to find your shifts. Nothing is sent anywhere."
    public static let accessOff = "Calendar access is off. You can turn it on in Settings."
    public static let exportRow = "Add to your calendar"
    public static let milestonesTitle = "Milestones"
    public static let seeAll = "See all"
    /// Badges shown on the card before "See all".
    public static let badgeLimit = 6

    /// "{n} shifts", with "1 shift" for one.
    static func shifts(_ n: Int) -> String { n == 1 ? "1 shift" : "\(n) shifts" }

    public static func foundText(_ n: Int) -> String { "Found \(shifts(n))" }
    public static func skippedText(_ m: Int) -> String { "Skipped \(m)" }
    public static func addText(_ n: Int) -> String { "Add \(shifts(n))" }
    public static func addedText(_ n: Int) -> String { "Added \(shifts(n))." }

    /// "Tue, Dec 8: Night, 7:00 PM to 7:00 AM".
    public static func previewLine(date: String, kind: ShiftSleepKind, start: String, end: String) -> String {
        "\(date): \(kind.label), \(start) to \(end)"
    }

    /// "New milestone: {Badge}" on Today.
    public static func newMilestoneText(_ id: MilestoneID) -> String { "New milestone: \(id.badge)" }

    /// The "Next" line for `id` at `value`.
    public static func nextText(_ id: MilestoneID, value: Int) -> String {
        "Next: \(id.badge) (\(progressText(id, value: value)))"
    }

    /// "12 of 30", or "Down 2 of 5 points" for the map drops.
    public static func progressText(_ id: MilestoneID, value: Int) -> String {
        switch id {
        case .mapDown5, .mapDown10: return "Down \(value) of \(id.threshold) points"
        default: return "\(value) of \(id.threshold)"
        }
    }

    /// Day if it starts 04:00 to 10:59, Evening 11:00 to 17:59, otherwise Night.
    public static func kind(forStart minute: Int) -> ShiftSleepKind {
        if (4 * 60)..<(11 * 60) ~= minute { return .day }
        if (11 * 60)..<(18 * 60) ~= minute { return .evening }
        return .night
    }

    /// Shifts from the events that start today .. today + days - 1. Events are taken in start order
    /// (then end, then title); the first one on a date wins, and dates in `existingDates` are left alone.
    public static func importEvents(_ events: [CalendarEvent], existingDates: Set<DayKey>, today: DayKey,
                                    days: Int = importDays) -> CalendarImport {
        let last = today.adding(days: days - 1)
        let ordered: [CalendarEvent] = events.enumerated().sorted { a, b in
            let x = a.element, y = b.element
            if x.start != y.start { return x.start < y.start }
            if x.end != y.end { return x.end < y.end }
            if x.title != y.title { return x.title < y.title }
            return a.offset < b.offset
        }.map(\.element)

        var shifts: [ImportedShift] = []
        var skipped: [SkippedEvent] = []
        var taken: Set<DayKey> = []
        for e in ordered {
            if e.allDay {
                skipped.append(SkippedEvent(title: e.title, reason: .allDay))
                continue
            }
            guard let s = LocalDateTime(e.start), let f = LocalDateTime(e.end) else {
                skipped.append(SkippedEvent(title: e.title, reason: .outsideRange))
                continue
            }
            let mins = f.minutes(since: s)
            if s.day < today || s.day > last {
                skipped.append(SkippedEvent(title: e.title, reason: .outsideRange))
                continue
            }
            if mins < minMinutes {
                skipped.append(SkippedEvent(title: e.title, reason: .tooShort))
                continue
            }
            if mins > maxMinutes {
                skipped.append(SkippedEvent(title: e.title, reason: .tooLong))
                continue
            }
            if existingDates.contains(s.day) {
                skipped.append(SkippedEvent(title: e.title, reason: .alreadyScheduled))
                continue
            }
            if taken.contains(s.day) {
                skipped.append(SkippedEvent(title: e.title, reason: .sameDay))
                continue
            }
            taken.insert(s.day)
            shifts.append(ImportedShift(date: s.day, kind: kind(forStart: s.minute), start: s.minute,
                                        end: (s.minute + mins) % 1440, title: e.title))
        }
        return CalendarImport(shifts: shifts, skipped: skipped)
    }

    /// Longest run of consecutive days (duplicates ignored).
    public static func bestStreak(_ dates: [DayKey]) -> Int {
        var best = 0, run = 0
        var prev: DayKey?
        for d in Set(dates).sorted() {
            run = (prev.map { d.days(since: $0) == 1 } ?? false) ? run + 1 : 1
            best = max(best, run)
            prev = d
        }
        return best
    }

    /// Rounds half away from zero.
    static func whole(_ x: Double) -> Int {
        x >= 0 ? Int(x + 0.5) : -Int(-x + 0.5)
    }

    /// What is reached, the next goal and the values. mapDrop is the first score minus the lowest
    /// later score (each rounded), 0 with fewer than 2 results.
    public static func milestones(_ stats: MilestoneStats) -> MilestoneResult {
        let scores = stats.mapScores
        var drop = 0
        if scores.count >= 2, let lowest = scores.dropFirst().map(whole).min() {
            drop = max(0, whole(scores[0]) - lowest)
        }
        let values = MilestoneValues(checkIns: Set(stats.checkInDates).count, bestStreak: bestStreak(stats.checkInDates),
                                     mapResults: scores.count, mapDrop: drop, goodThings: stats.goodThings,
                                     sessionDays: stats.sessionDays, plannedShifts: stats.plannedShifts,
                                     hardShifts: stats.hardShifts)
        let reached = MilestoneID.allCases.filter { values[keyPath: $0.rule.value] >= $0.threshold }
        let next = MilestoneID.allCases.first { !reached.contains($0) && $0 != .hardShiftCare }
        return MilestoneResult(reached: reached, next: next, values: values)
    }

    /// Reached milestones newest first: by when they were first seen (`seen` is in the order seen,
    /// oldest first; ones not seen yet are newest), then later in the table first.
    public static func badgeOrder(reached: [MilestoneID], seen: [String]) -> [MilestoneID] {
        func rank(_ id: MilestoneID) -> Int { seen.firstIndex(of: id.rawValue) ?? Int.max }
        func table(_ id: MilestoneID) -> Int { MilestoneID.allCases.firstIndex(of: id) ?? 0 }
        return reached.sorted { a, b in
            rank(a) != rank(b) ? rank(a) > rank(b) : table(a) > table(b)
        }
    }

    /// `result` with every milestone already seen counted as reached, so a badge stays once earned
    /// (My shifts drops old shifts when it is saved, so the planned-shifts count can fall back under
    /// 10). The "Next" goal is chosen again from what is left.
    public static func keepingSeen(_ result: MilestoneResult, seen: [String]) -> MilestoneResult {
        let seenIDs = Set(seen)
        let reached = MilestoneID.allCases.filter { result.reached.contains($0) || seenIDs.contains($0.rawValue) }
        let next = MilestoneID.allCases.first { !reached.contains($0) && $0 != .hardShiftCare }
        return MilestoneResult(reached: reached, next: next, values: result.values)
    }

    /// Reached milestones not in `seen`, newest first.
    public static func unseen(reached: [MilestoneID], seen: [String]) -> [MilestoneID] {
        badgeOrder(reached: reached.filter { !seen.contains($0.rawValue) }, seen: seen)
    }

    /// `seen` with the newly reached ids added at the end, in table order.
    public static func seenAdding(_ reached: [MilestoneID], to seen: [String]) -> [String] {
        seen + reached.map(\.rawValue).filter { !seen.contains($0) }
    }
}

// MARK: - Add to your calendar (.ics, RFC 5545)

/// One shift as a calendar event, in floating local time.
public struct ShiftCalendarEvent: Equatable, Sendable {
    public var date: DayKey
    public var kind: ShiftSleepKind
    public var start: Int
    public var end: Int
    /// "Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.", or nil without a plan.
    public var description: String?

    public init(date: DayKey, kind: ShiftSleepKind, start: Int, end: Int, description: String? = nil) {
        self.date = date
        self.kind = kind
        self.start = start
        self.end = end
        self.description = description
    }

    /// "Night shift".
    public var title: String { "\(kind.label) shift" }

    /// "2026-12-08-shift@nurseburnoutguard".
    public var uid: String { "\(date.description)-shift@nurseburnoutguard" }
}

public enum ShiftCalendarFile {
    public static let prodID = "-//Shiftbloom//My shifts//EN"
    public static let fileName = "My shifts.ics"

    /// "Sleep {start} to {end}. Last caffeine {time}."
    public static func description(sleep: String, wake: String, caffeine: String) -> String {
        "Sleep \(sleep) to \(wake). Last caffeine \(caffeine)."
    }

    /// The shifts in the strip, today and later, each with its sleep plan's description.
    /// `time` formats a plan minute (from midnight of the shift's day, may be negative or 1440 and over).
    public static func events(_ shifts: [RosterShift], today: DayKey, commute: Int,
                              time: (Int, DayKey) -> String) -> [ShiftCalendarEvent] {
        shifts.filter { (0..<ShiftSchedule.horizonDays).contains($0.date.days(since: today)) }
            .sorted { $0.date < $1.date }
            .map { s in
                var text: String?
                if let plan = ShiftSleepPlanner.plan(kind: s.kind, start: s.start, end: s.end, commute: commute) {
                    let caffeine: Int = plan.minute(of: .caffeineCutoff) ?? plan.sleepStart
                    text = description(sleep: time(plan.sleepStart, s.date), wake: time(plan.sleepEnd, s.date),
                                       caffeine: time(caffeine, s.date))
                }
                return ShiftCalendarEvent(date: s.date, kind: s.kind, start: s.start, end: s.end, description: text)
            }
    }

    /// The whole file: CRLF line endings, lines folded at 75 octets, text escaped.
    public static func ics(_ events: [ShiftCalendarEvent], now: Date) -> String {
        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:" + prodID, "CALSCALE:GREGORIAN", "METHOD:PUBLISH"]
        let stamp = utcStamp(now)
        for e in events {
            lines.append("BEGIN:VEVENT")
            lines.append("UID:" + e.uid)
            lines.append("DTSTAMP:" + stamp)
            lines.append("DTSTART:" + localStamp(e.date, minute: e.start))
            let endMinute: Int = e.end <= e.start ? e.end + 1440 : e.end
            lines.append("DTEND:" + localStamp(e.date, minute: endMinute))
            lines.append("SUMMARY:" + escape(e.title))
            if let d = e.description { lines.append("DESCRIPTION:" + escape(d)) }
            lines.append("END:VEVENT")
        }
        lines.append("END:VCALENDAR")
        return lines.map(fold).map { $0 + "\r\n" }.joined()
    }

    /// Escapes TEXT values: backslash, semicolon, comma and newlines.
    public static func escape(_ text: String) -> String {
        var out = ""
        var previousCR = false
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\\": out += "\\\\"
            case ";": out += "\\;"
            case ",": out += "\\,"
            case "\r": out += "\\n"
            case "\n" where previousCR: break
            case "\n": out += "\\n"
            default: out.unicodeScalars.append(scalar)
            }
            previousCR = scalar == "\r"
        }
        return out
    }

    /// Folds a content line so no line is longer than 75 octets, never inside a UTF-8 character.
    /// Continuation lines start with one space.
    public static func fold(_ line: String) -> String {
        var parts: [String] = []
        var current = ""
        var octets = 0
        var limit = 75
        for scalar in line.unicodeScalars {
            let size = String(scalar).utf8.count
            if octets + size > limit {
                parts.append(current)
                current = ""
                octets = 0
                limit = 74
            }
            current.unicodeScalars.append(scalar)
            octets += size
        }
        parts.append(current)
        return parts.joined(separator: "\r\n ")
    }

    /// "YYYYMMDDTHHMMSS" floating local time; `minute` may be 1440 and over (the next day).
    static func localStamp(_ day: DayKey, minute: Int) -> String {
        let d = day.adding(days: minute / 1440)
        let m = minute % 1440
        return String(format: "%04d%02d%02dT%02d%02d00", d.year, d.month, d.day, m / 60, m % 60)
    }

    /// "YYYYMMDDTHHMMSSZ" in UTC.
    static func utcStamp(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let p = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return String(format: "%04d%02d%02dT%02d%02d%02dZ", p.year ?? 1970, p.month ?? 1, p.day ?? 1,
                      p.hour ?? 0, p.minute ?? 0, p.second ?? 0)
    }
}
