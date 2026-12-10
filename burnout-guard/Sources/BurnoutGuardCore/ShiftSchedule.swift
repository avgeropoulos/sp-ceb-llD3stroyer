import Foundation

// My shifts (docs/NURSE-SHIFTS.md part 1), Shiftbloom only.
// tools/shift_sleep_engine.py `schedule()` is the reference; `ShiftSchedule.schedule` must match
// `scheduleCases` in evidence/golden/shift_sleep_cases.json exactly. The alert wording is here
// too, so it is unit-tested. General sleep tips from published research, not medical advice.

/// One shift in a schedule: `day` 0 is today. Times are minutes of the day (0..1439);
/// an end at or before the start is the next day.
public struct ScheduledShift: Equatable, Sendable {
    public var day: Int
    public var kind: ShiftSleepKind
    public var start: Int
    public var end: Int
    public var commute: Int

    public init(day: Int, kind: ShiftSleepKind, start: Int, end: Int, commute: Int = ShiftSleepPlanner.defaultCommute) {
        self.day = day
        self.kind = kind
        self.start = start
        self.end = end
        self.commute = commute
    }
}

/// A shift with its sleep plan. Plan minutes count from midnight of the shift's own day.
public struct ScheduledShiftPlan: Equatable, Sendable {
    public let shift: ScheduledShift
    public let plan: ShiftSleepPlan

    /// Minutes from midnight today.
    public var absoluteStart: Int { shift.day * 1440 + shift.start }
    public var absoluteEnd: Int { absoluteStart + plan.length }
}

/// 3 or more night shifts on consecutive days.
public struct NightRun: Equatable, Sendable {
    public let firstDay: Int
    public let nights: Int
    /// From the run's last shift end to the next shift start; nil if there is no later shift.
    public let restMinutes: Int?
}

/// 11 hours or less between one shift's end and the next one's start.
public struct QuickReturn: Equatable, Sendable {
    public let fromDay: Int
    public let toDay: Int
    public let gapMinutes: Int
}

/// A shift that starts before the previous one ends.
public struct ShiftOverlap: Equatable, Sendable {
    public let fromDay: Int
    public let toDay: Int
}

public struct ShiftScheduleResult: Equatable, Sendable {
    /// Sorted by day.
    public let shifts: [ScheduledShiftPlan]
    public let nightRuns: [NightRun]
    public let quickReturns: [QuickReturn]
    public let overlaps: [ShiftOverlap]
}

/// One alert row under the next-shift line, with the Sources entries it links to.
public struct ShiftAlert: Equatable, Sendable {
    public enum Kind: String, Sendable { case nightRun, quickReturn, overlap }

    public let kind: Kind
    /// The day (0 = today) the alert is about: the run's first night, or the later shift.
    public let day: Int
    public let text: String
    public let evidenceIDs: [String]
}

public enum ShiftSchedule {
    public static let quickReturn = 11 * 60       // quick-returns
    public static let nightRunAlert = 3           // night-run-fatigue
    public static let restAfterRun = 55 * 60      // rest-after-nights
    /// The strip and the reminders cover today and the next 13 days.
    public static let horizonDays = 14

    public static let title = "My shifts"
    public static let emptyLine = "Add your next shifts, or import them from your calendar in one tap."
    public static let reminderSwitch = "Remind me before each shift"

    /// The schedule for any order of shifts (at most one per day). Shifts the planner
    /// rejects (shorter than 4 or longer than 16 hours) are left out.
    public static func schedule(_ shifts: [ScheduledShift]) -> ShiftScheduleResult {
        let planned: [ScheduledShiftPlan] = shifts
            .enumerated()
            .sorted { $0.element.day != $1.element.day ? $0.element.day < $1.element.day : $0.offset < $1.offset }
            .compactMap { pair in
                let s = pair.element
                guard let p = ShiftSleepPlanner.plan(kind: s.kind, start: s.start, end: s.end, commute: s.commute) else {
                    return nil
                }
                return ScheduledShiftPlan(shift: s, plan: p)
            }

        var quick: [QuickReturn] = []
        var overlaps: [ShiftOverlap] = []
        for (a, b) in zip(planned, planned.dropFirst()) {
            let gap = b.absoluteStart - a.absoluteEnd
            if gap < 0 {
                overlaps.append(ShiftOverlap(fromDay: a.shift.day, toDay: b.shift.day))
            } else if gap <= quickReturn {
                quick.append(QuickReturn(fromDay: a.shift.day, toDay: b.shift.day, gapMinutes: gap))
            }
        }

        var runs: [NightRun] = []
        var i = 0
        while i < planned.count {
            guard planned[i].shift.kind == .night else {
                i += 1
                continue
            }
            var j = i
            while j + 1 < planned.count, planned[j + 1].shift.kind == .night,
                  planned[j + 1].shift.day == planned[j].shift.day + 1 {
                j += 1
            }
            let nights = j - i + 1
            if nights >= nightRunAlert {
                let rest: Int? = j + 1 < planned.count ? planned[j + 1].absoluteStart - planned[j].absoluteEnd : nil
                runs.append(NightRun(firstDay: planned[i].shift.day, nights: nights, restMinutes: rest))
            }
            i = j + 1
        }
        return ShiftScheduleResult(shifts: planned, nightRuns: runs, quickReturns: quick, overlaps: overlaps)
    }

    // MARK: - Wording

    /// "{h} hours", with "1 hour" for one.
    static func hours(_ minutes: Int) -> String {
        let h = max(minutes, 0) / 60
        return h == 1 ? "1 hour" : "\(h) hours"
    }

    /// The night-run alert, with the rest sentence when the break after it is under 55 hours.
    public static func nightRunText(nights: Int, weekday: String, restMinutes: Int?) -> String {
        var text = "\(nights) nights in a row from \(weekday). Fatigue tends to build by the second and third night."
        if let rest = restMinutes, rest < restAfterRun {
            text += " Only \(hours(rest)) off after. A longer break after a run of nights went with less exhaustion."
        }
        return text
    }

    /// The quick-return alert; "less than an hour" under 60 minutes.
    public static func quickReturnText(gapMinutes: Int, fromWeekday: String, toWeekday: String) -> String {
        let span: String = gapMinutes < 60 ? "less than an hour" : hours(gapMinutes)
        return "Only \(span) between \(fromWeekday) and \(toWeekday) shifts. Short gaps between shifts are linked with shorter sleep and fatigue."
    }

    public static func overlapText(weekday: String) -> String {
        "\(weekday)'s shift starts before the one before it ends. Check the times."
    }

    /// "Next: Night, Tue 7:00 PM. Sleep 8:00 AM to 3:00 PM, last caffeine 2:00 AM."
    public static func nextShiftLine(kind: ShiftSleepKind, day: String, start: String, sleep: String,
                                     wake: String, caffeine: String) -> String {
        "Next: \(kind.label), \(day) \(start). Sleep \(sleep) to \(wake), last caffeine \(caffeine)."
    }

    /// The alert rows: night runs, then quick returns, then overlaps, each by day.
    /// `weekday` names a day offset (0 = today), e.g. "Tuesday".
    public static func alerts(_ result: ShiftScheduleResult, weekday: (Int) -> String) -> [ShiftAlert] {
        var out: [ShiftAlert] = []
        for run in result.nightRuns {
            var ids = ["night-run-fatigue"]
            if let rest = run.restMinutes, rest < restAfterRun { ids.append("rest-after-nights") }
            out.append(ShiftAlert(kind: .nightRun, day: run.firstDay,
                                  text: nightRunText(nights: run.nights, weekday: weekday(run.firstDay),
                                                     restMinutes: run.restMinutes),
                                  evidenceIDs: ids))
        }
        for q in result.quickReturns {
            out.append(ShiftAlert(kind: .quickReturn, day: q.toDay,
                                  text: quickReturnText(gapMinutes: q.gapMinutes, fromWeekday: weekday(q.fromDay),
                                                        toWeekday: weekday(q.toDay)),
                                  evidenceIDs: ["quick-returns"]))
        }
        for o in result.overlaps {
            out.append(ShiftAlert(kind: .overlap, day: o.toDay, text: overlapText(weekday: weekday(o.toDay)),
                                  evidenceIDs: []))
        }
        return out
    }
}

// MARK: - The stored roster

/// One saved shift, keyed by calendar date (not day offset). Stored on the phone, exported, deleted.
public struct RosterShift: Codable, Equatable, Sendable {
    public var date: DayKey
    public var kind: ShiftSleepKind
    /// Minutes of the day (0..1439); an end at or before the start is the next day.
    public var start: Int
    public var end: Int

    public init(date: DayKey, kind: ShiftSleepKind, start: Int, end: Int) {
        self.date = date
        self.kind = kind
        self.start = min(max(start, 0), 1439)
        self.end = min(max(end, 0), 1439)
    }

    /// The kind's default times (the planner's).
    public static func defaults(date: DayKey, kind: ShiftSleepKind) -> RosterShift {
        RosterShift(date: date, kind: kind, start: kind.defaultStartMinute, end: kind.defaultEndMinute)
    }

    /// The short label on a strip tile: "Day", "Eve" or "Night".
    public var shortLabel: String { kind.shortLabel }
}

extension ShiftSleepKind {
    /// The strip tile's label.
    public var shortLabel: String {
        switch self {
        case .day: return "Day"
        case .evening: return "Eve"
        case .night: return "Night"
        }
    }

    /// The strip tile's SF Symbol: sun, sunset or moon.
    public var symbolName: String {
        switch self {
        case .day: return "sun.max"
        case .evening: return "sunset"
        case .night: return "moon"
        }
    }

    /// The check-in's answer for this kind of shift.
    public var shiftType: ShiftType {
        switch self {
        case .day: return .day
        case .evening: return .evening
        case .night: return .night
        }
    }
}

/// A reminder before one scheduled shift: the planner's caffeine cut-off or wind-down.
public struct ShiftReminderMoment: Equatable, Sendable {
    /// -1 = yesterday, 0 = today ... horizonDays - 1. Used for the notification's fixed id.
    public let day: Int
    public let item: ShiftSleepItemID
    public let date: Date
}

public enum ShiftRoster {
    /// Drops shifts before `keepFrom`, keeps one per date (the last given), sorted by date.
    public static func cleaned(_ shifts: [RosterShift], keepFrom: DayKey) -> [RosterShift] {
        var byDate: [DayKey: RosterShift] = [:]
        for s in shifts where s.date >= keepFrom { byDate[s.date] = s }
        return byDate.values.sorted { $0.date < $1.date }
    }

    /// Shifts kept when loading: from yesterday on, so the check-in can preselect yesterday's shift.
    /// Only today and later are shown and planned.
    public static func loaded(_ shifts: [RosterShift], today: DayKey) -> [RosterShift] {
        cleaned(shifts, keepFrom: today.adding(days: -1))
    }

    /// Shifts kept when loading in the nurse app with Hours and pay: from yesterday or from the start of
    /// the previous pay period (docs/NURSE-TOOLS.md part 1), whichever is earlier, so past shifts still
    /// count towards the current and the previous period's hours.
    public static func loaded(_ shifts: [RosterShift], today: DayKey, paySettings: PaySettings) -> [RosterShift] {
        let periodStart = NurseTools.previousPeriodStart(today: today, settings: paySettings)
        return cleaned(shifts, keepFrom: min(today.adding(days: -1), periodStart))
    }

    /// The roster with `shift` saved on its date, or the date cleared when `shift` is nil ("Off").
    public static func setting(_ shift: RosterShift?, on date: DayKey, in shifts: [RosterShift]) -> [RosterShift] {
        var next = shifts.filter { $0.date != date }
        if let shift {
            var s = shift
            s.date = date
            next.append(s)
        }
        return next.sorted { $0.date < $1.date }
    }

    public static func shift(on date: DayKey, in shifts: [RosterShift]) -> RosterShift? {
        shifts.first { $0.date == date }
    }

    /// The 14 days of the strip, today first.
    public static func stripDays(today: DayKey) -> [DayKey] {
        (0..<ShiftSchedule.horizonDays).map { today.adding(days: $0) }
    }

    /// Today and later, within the 14 days, as day offsets with the planner's commute.
    public static func scheduled(_ shifts: [RosterShift], today: DayKey, commute: Int) -> [ScheduledShift] {
        shifts.compactMap { s in
            let day = s.date.days(since: today)
            guard (0..<ShiftSchedule.horizonDays).contains(day) else { return nil }
            return ScheduledShift(day: day, kind: s.kind, start: s.start, end: s.end, commute: commute)
        }
    }

    /// The check-in's preselected answer: yesterday's scheduled shift, if any ("Off" is never preselected).
    public static func checkInShift(_ shifts: [RosterShift], today: DayKey) -> ShiftType? {
        shift(on: today.adding(days: -1), in: shifts)?.kind.shiftType
    }

    /// The date and time of a plan minute for a shift `day` days after `today`.
    public static func date(ofMinute minute: Int, day: Int, today: Date, calendar: Calendar = .current) -> Date {
        let midnight = calendar.startOfDay(for: today)
        let shiftDay = calendar.date(byAdding: .day, value: day, to: midnight) ?? midnight.addingTimeInterval(Double(day) * 86_400)
        return ShiftSleepPlanner.date(ofMinute: minute, startDay: shiftDay, calendar: calendar)
    }

    /// The first planned shift that has not started yet.
    public static func nextShift(_ result: ShiftScheduleResult, now: Date, calendar: Calendar = .current) -> ScheduledShiftPlan? {
        result.shifts.first { date(ofMinute: $0.shift.start, day: $0.shift.day, today: now, calendar: calendar) > now }
    }

    /// The planner's inputs for a scheduled shift: its kind, day and times, keeping the commute
    /// and reminder switches of `base`.
    public static func plannerInputs(for shift: ScheduledShift, base: ShiftSleepInputs, now: Date,
                                     calendar: Calendar = .current) -> ShiftSleepInputs {
        var next = base
        next.kind = shift.kind
        next.start = date(ofMinute: shift.start, day: shift.day, today: now, calendar: calendar)
        next.endMinute = shift.end
        return next
    }

    /// Day offsets that can carry a reminder: yesterday (a night shift still running, whose
    /// wind-down is this morning) through the last day of the strip.
    public static let reminderDays: Range<Int> = -1..<ShiftSchedule.horizonDays

    /// The shifts the reminders are planned from: `scheduled` plus yesterday's shift as day -1.
    public static func reminderSchedule(_ shifts: [RosterShift], today: DayKey, commute: Int) -> ShiftScheduleResult {
        var all: [ScheduledShift] = scheduled(shifts, today: today, commute: commute)
        if let y = shift(on: today.adding(days: -1), in: shifts) {
            all.append(ScheduledShift(day: -1, kind: y.kind, start: y.start, end: y.end, commute: commute))
        }
        return ShiftSchedule.schedule(all)
    }

    /// The caffeine and wind-down reminders for every shift, at times still ahead of `now`,
    /// in day order (caffeine first on a tie of day).
    public static func reminderMoments(_ result: ShiftScheduleResult, now: Date,
                                       calendar: Calendar = .current) -> [ShiftReminderMoment] {
        var out: [ShiftReminderMoment] = []
        for entry in result.shifts where reminderDays.contains(entry.shift.day) {
            for item in [ShiftSleepItemID.caffeineCutoff, .windDown] {
                guard let minute = entry.plan.minute(of: item) else { continue }
                let when = date(ofMinute: minute, day: entry.shift.day, today: now, calendar: calendar)
                if when > now { out.append(ShiftReminderMoment(day: entry.shift.day, item: item, date: when)) }
            }
        }
        return out
    }
}
