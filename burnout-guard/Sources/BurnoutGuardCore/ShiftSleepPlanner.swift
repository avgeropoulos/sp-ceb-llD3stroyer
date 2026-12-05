import Foundation

// The shift sleep planner (docs/NURSE-HOOK.md, part 3), Nurse Burnout Guard only.
// tools/shift_sleep_engine.py `plan()` is the reference; this file must match
// evidence/golden/shift_sleep_cases.json exactly (whole minutes, same item order,
// invalid cases rejected). General sleep tips from published research, not medical advice.

/// The kind of shift being planned around.
public enum ShiftSleepKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case day, evening, night

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .day: return "Day"
        case .evening: return "Evening"
        case .night: return "Night"
        }
    }

    /// Default start and end, as minutes of the day: Day 07:00 to 19:00,
    /// Evening 15:00 to 23:00, Night 19:00 to 07:00.
    public var defaultStartMinute: Int {
        switch self {
        case .day: return 7 * 60
        case .evening: return 15 * 60
        case .night: return 19 * 60
        }
    }

    public var defaultEndMinute: Int {
        switch self {
        case .day: return 19 * 60
        case .evening: return 23 * 60
        case .night: return 7 * 60
        }
    }

    /// The check-in's shift, if it is one the planner covers.
    public init?(_ shift: ShiftType?) {
        switch shift {
        case .day: self = .day
        case .evening: self = .evening
        case .night: self = .night
        default: return nil
        }
    }
}

/// One row of the plan. Declaration order is the tie order for rows on the same minute.
public enum ShiftSleepItemID: String, Codable, CaseIterable, Sendable {
    case shiftStart, nap, shiftEnd, sunglasses, driveCheck, caffeineCutoff, windDown, sleep, wake

    public var title: String {
        switch self {
        case .shiftStart: return "Shift starts"
        case .nap: return "Nap on a break, if your unit allows"
        case .shiftEnd: return "Shift ends"
        case .sunglasses: return "Sunglasses on the way home"
        case .driveCheck: return "Too sleepy to drive? Nap first or get a ride"
        case .caffeineCutoff: return "Last caffeine"
        case .windDown: return "Start winding down"
        case .sleep: return "Sleep"
        case .wake: return "Wake up"
        }
    }

    /// The one line under the title, if any.
    public var line: String? {
        switch self {
        case .nap: return "In studies of night workers, a planned nap on shift lowered sleepiness. Expect a few groggy minutes after."
        case .sunglasses: return "Night shift nurses slept better in the day when they cut morning light on the way home."
        case .driveCheck: return "After a run of 12-hour night shifts, nurses drove less safely in a simulator."
        case .caffeineCutoff: return "Caffeine even 6 hours before bed disturbed sleep in a study."
        case .windDown: return "Dim the lights and put your phone away."
        case .sleep: return "Aim for at least 7 hours."
        case .shiftStart, .shiftEnd, .wake: return nil
        }
    }

    /// The evidence entry in the bundled content, if any.
    public var evidenceID: String? {
        switch self {
        case .nap: return "night-shift-naps"
        case .sunglasses: return "morning-light-nurses"
        case .driveCheck: return "night-shift-driving"
        case .caffeineCutoff: return "caffeine-six-hours"
        case .sleep: return "seven-hours-sleep"
        case .shiftStart, .shiftEnd, .windDown, .wake: return nil
        }
    }

    /// Rank for ties on the same minute.
    var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

public struct ShiftSleepItem: Equatable, Sendable, Identifiable {
    public let id: ShiftSleepItemID
    /// Minutes from midnight on the day the shift starts (may be negative or 1440 and over).
    public let minute: Int

    public init(id: ShiftSleepItemID, minute: Int) {
        self.id = id
        self.minute = minute
    }
}

public struct ShiftSleepPlan: Equatable, Sendable {
    /// Shift length in minutes.
    public let length: Int
    public let sleepStart: Int
    public let sleepEnd: Int
    /// Sorted by minute, ties in ShiftSleepItemID order.
    public let items: [ShiftSleepItem]

    public func minute(of id: ShiftSleepItemID) -> Int? {
        items.first { $0.id == id }?.minute
    }
}

public enum ShiftSleepPlanner {
    public static let sleepMinutes = 7 * 60       // seven-hours-sleep
    public static let caffeineGap = 6 * 60        // caffeine-six-hours
    public static let windDown = 30               // wind-down before sleep, and settling in after getting home
    public static let getReady = 60               // from waking to leaving for a day shift
    public static let longShift = 12 * 60         // night-shift-driving
    public static let minLength = 4 * 60
    public static let maxLength = 16 * 60
    public static let maxCommute = 180
    /// The commute stepper on the planner screen.
    public static let commuteRange = 0...120
    public static let commuteStep = 5
    public static let defaultCommute = 30

    public static let invalidLengthMessage = "Shifts of 4 to 16 hours only."
    public static let footer = "General sleep tips from published research, not medical advice. If you are often too sleepy to function or drive, talk with your doctor."
    public static let title = "Plan sleep around your next shift"
    public static let cardLine = "When to stop caffeine, wind down and sleep."

    /// Minutes from start to end on a 24-hour clock; an end at or before the start is the next day.
    public static func shiftLength(start: Int, end: Int) -> Int {
        let length = ((end - start) % 1440 + 1440) % 1440
        return length == 0 ? 1440 : length
    }

    /// The plan for one shift, or nil for a shift shorter than 4 or longer than 16 hours
    /// (or a time outside 0..1439). start, end: minute of the day; commute: minutes.
    public static func plan(kind: ShiftSleepKind, start: Int, end: Int, commute: Int) -> ShiftSleepPlan? {
        guard (0..<1440).contains(start), (0..<1440).contains(end) else { return nil }
        let length = shiftLength(start: start, end: end)
        guard (minLength...maxLength).contains(length) else { return nil }
        let travel = min(max(commute, 0), maxCommute)
        let shiftStart = start
        let shiftEnd = start + length

        let sleep: Int
        let wake: Int
        if kind == .day {
            // Sleep the night before, waking in time to get ready and travel in.
            wake = shiftStart - travel - getReady
            sleep = wake - sleepMinutes
        } else {
            // Sleep after the shift, once home and settled.
            sleep = shiftEnd + travel + windDown
            wake = sleep + sleepMinutes
        }

        var items: [ShiftSleepItem] = [
            ShiftSleepItem(id: .caffeineCutoff, minute: sleep - caffeineGap),
            ShiftSleepItem(id: .windDown, minute: sleep - windDown),
            ShiftSleepItem(id: .sleep, minute: sleep),
            ShiftSleepItem(id: .wake, minute: wake),
            ShiftSleepItem(id: .shiftStart, minute: shiftStart),
            ShiftSleepItem(id: .shiftEnd, minute: shiftEnd)
        ]
        if kind == .night {
            items.append(ShiftSleepItem(id: .nap, minute: shiftStart + length / 2))
            items.append(ShiftSleepItem(id: .sunglasses, minute: shiftEnd))
        }
        if kind == .night || length >= longShift {
            items.append(ShiftSleepItem(id: .driveCheck, minute: shiftEnd))
        }
        items.sort { a, b in
            a.minute != b.minute ? a.minute < b.minute : a.id.rank < b.id.rank
        }
        return ShiftSleepPlan(length: length, sleepStart: sleep, sleepEnd: wake, items: items)
    }

    /// The plan for saved inputs (start taken from the start date's time of day).
    public static func plan(_ inputs: ShiftSleepInputs, calendar: Calendar = .current) -> ShiftSleepPlan? {
        plan(kind: inputs.kind, start: inputs.startMinute(calendar: calendar), end: inputs.endMinute,
             commute: inputs.commute)
    }

    /// The date and time of a plan minute, counted from midnight of the shift's start day.
    /// The minute is a wall-clock time on its day, so a daylight saving change keeps "7:00 PM" at 7:00 PM.
    public static func date(ofMinute minute: Int, startDay: Date, calendar: Calendar = .current) -> Date {
        let midnight = calendar.startOfDay(for: startDay)
        let days = dayOffset(ofMinute: minute)
        let rest = minute - days * 1440
        guard let day = calendar.date(byAdding: .day, value: days, to: midnight),
              let date = calendar.date(bySettingHour: rest / 60, minute: rest % 60, second: 0, of: day) else {
            return midnight.addingTimeInterval(Double(minute) * 60)
        }
        return date
    }

    /// Whole days from the start day: -1 the day before, 0 the start day, 1 the next day.
    public static func dayOffset(ofMinute minute: Int) -> Int {
        minute >= 0 ? minute / 1440 : -((-minute + 1439) / 1440)
    }

    /// The next time `minute` of the day comes round after `now` (today if still ahead, else tomorrow).
    public static func nextOccurrence(ofMinute minute: Int, after now: Date, calendar: Calendar = .current) -> Date {
        let today = date(ofMinute: minute, startDay: now, calendar: calendar)
        if today > now { return today }
        return calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
    }
}

/// The planner's last inputs and reminder switches. Stored on the phone, exported, deleted with the rest.
public struct ShiftSleepInputs: Codable, Equatable, Sendable {
    public var kind: ShiftSleepKind
    /// The date and time the shift starts.
    public var start: Date
    /// The minute of the day the shift ends (0..1439); at or before the start time means the next day.
    public var endMinute: Int
    public var commute: Int
    public var caffeineReminder: Bool
    public var windDownReminder: Bool

    public init(kind: ShiftSleepKind, start: Date, endMinute: Int, commute: Int = ShiftSleepPlanner.defaultCommute,
                caffeineReminder: Bool = false, windDownReminder: Bool = false) {
        self.kind = kind
        self.start = start
        self.endMinute = min(max(endMinute, 0), 1439)
        self.commute = min(max(commute, ShiftSleepPlanner.commuteRange.lowerBound), ShiftSleepPlanner.commuteRange.upperBound)
        self.caffeineReminder = caffeineReminder
        self.windDownReminder = windDownReminder
    }

    /// Defaults: the last check-in's shift if it was day, evening or night, else day; that shift's
    /// default times, starting at the next occurrence of its start time; a 30-minute commute.
    public static func defaults(lastShift: ShiftType?, now: Date, calendar: Calendar = .current) -> ShiftSleepInputs {
        let kind = ShiftSleepKind(lastShift) ?? .day
        let start = ShiftSleepPlanner.nextOccurrence(ofMinute: kind.defaultStartMinute, after: now, calendar: calendar)
        return ShiftSleepInputs(kind: kind, start: start, endMinute: kind.defaultEndMinute)
    }

    /// Minute of the day the shift starts.
    public func startMinute(calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: start)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// True when the end time falls on the day after the start.
    public func endsNextDay(calendar: Calendar = .current) -> Bool {
        endMinute <= startMinute(calendar: calendar)
    }

    /// The same inputs switched to another kind of shift: that kind's default times on the same start day.
    public func switching(to newKind: ShiftSleepKind, calendar: Calendar = .current) -> ShiftSleepInputs {
        var next = self
        next.kind = newKind
        next.start = ShiftSleepPlanner.date(ofMinute: newKind.defaultStartMinute, startDay: start, calendar: calendar)
        next.endMinute = newKind.defaultEndMinute
        return next
    }

    private enum CodingKeys: String, CodingKey {
        case kind, start, endMinute, commute, caffeineReminder, windDownReminder
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = ShiftSleepKind(rawValue: try c.decodeIfPresent(String.self, forKey: .kind) ?? "") ?? .day
        self.init(kind: kind,
                  start: try c.decode(Date.self, forKey: .start),
                  endMinute: try c.decodeIfPresent(Int.self, forKey: .endMinute) ?? kind.defaultEndMinute,
                  commute: try c.decodeIfPresent(Int.self, forKey: .commute) ?? ShiftSleepPlanner.defaultCommute,
                  caffeineReminder: try c.decodeIfPresent(Bool.self, forKey: .caffeineReminder) ?? false,
                  windDownReminder: try c.decodeIfPresent(Bool.self, forKey: .windDownReminder) ?? false)
    }
}
