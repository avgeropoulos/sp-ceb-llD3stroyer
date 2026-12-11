import Foundation

// Shiftbloom's first-week fixes (docs/SHIFTBLOOM-FIRST-WEEK.md), nurse edition only.
// The roster-aware timing (the break reminder, the evening reminders, the check-in's shift length),
// the Outlook heads-up and the new wording live here, so they are unit-tested.
// Times are wall-clock minutes on their own day, as in ShiftRoster, so daylight saving keeps them.

public enum FirstWeek {
    // MARK: - A.2 After a hard shift from the paywall

    /// The text button under Restore on the paywall. It opens After a hard shift, free.
    public static let paywallHardShift = "Had a hard shift? Take a moment (free)"

    // MARK: - A.3 The founder story in Settings

    public static let founderStoryTitle = "Why Shiftbloom exists"

    // MARK: - A.4 The reminder after the first check-in

    public static let reminderTitle = "Same time tomorrow?"
    public static let reminderAccept = "Remind me"
    public static let reminderDecline = "Not now"

    /// "A gentle reminder at 7:30 AM, or pick another time."
    public static func reminderLine(time: String) -> String {
        "A gentle reminder at \(time), or pick another time."
    }

    /// The minute of the day rounded to the nearest 15 minutes (halfway rounds up), wrapping at midnight.
    public static func roundedReminderMinute(_ minuteOfDay: Int) -> Int {
        let m = ((minuteOfDay % 1440) + 1440) % 1440
        return ((m + 7) / 15 * 15) % 1440
    }

    // MARK: - B.5 The break reminder fits the shift

    public static let breakHours = 4
    public static let breakButtonPlain = "Remind me in 4 hours"
    public static let breakButtonRoster = "Remind me 4 hours into my next shift"

    /// The shift under way at `now`, if any, else the first one that has not started yet.
    public static func breakShift(_ result: ShiftScheduleResult, now: Date,
                                  calendar: Calendar = .current) -> ScheduledShiftPlan? {
        if let current = shiftInProgress(result, now: now, calendar: calendar) { return current }
        return ShiftRoster.nextShift(result, now: now, calendar: calendar)
    }

    /// When the break reminder fires: 4 hours after that shift's start, or 4 hours from now when the shift
    /// is under way and its 4-hour mark has already passed. Nil with no shift (the plain 4 hours from now).
    public static func breakReminderDate(_ result: ShiftScheduleResult, now: Date,
                                         calendar: Calendar = .current) -> Date? {
        guard let shift = breakShift(result, now: now, calendar: calendar) else { return nil }
        let start: Date = ShiftRoster.date(ofMinute: shift.shift.start, day: shift.shift.day, today: now, calendar: calendar)
        let interval = TimeInterval(breakHours * 3600)
        let mark: Date = start.addingTimeInterval(interval)
        return mark > now ? mark : now.addingTimeInterval(interval)
    }

    /// The button on the break nudge: the roster wording when there is a shift to aim at.
    public static func breakButton(hasShift: Bool) -> String {
        hasShift ? breakButtonRoster : breakButtonPlain
    }

    // MARK: - B.6 Evening reminders skip work and sleep

    /// The streak reminder's time, 19:00.
    public static let streakReminderMinute = NurseProgress.reminderHour * 60
    /// A moved reminder must still fire before 23:00 on its own evening.
    public static let latestMinute = 23 * 60
    /// A moved reminder fires 1 hour after the sleep window ends.
    public static let afterSleep = 60
    /// Three good things reminders are planned one day at a time over the next 7 days, to stay within
    /// iOS's 64 pending notifications (NotificationBudget).
    public static let reminderDays = NotificationBudget.goodThingsOneOffs

    /// A busy stretch: a shift with its planned sleep window, as dates.
    public struct Busy: Equatable, Sendable {
        public let start: Date
        /// The end of the shift's sleep window, or the shift's end when its sleep comes before it (a day shift).
        public let end: Date
    }

    /// Each shift and its sleep window, as one stretch from the earlier start to the later end.
    /// `result` should include yesterday's shift (ShiftRoster.reminderSchedule), whose sleep can run into today.
    public static func busyStretches(_ result: ShiftScheduleResult, today: Date,
                                     calendar: Calendar = .current) -> [Busy] {
        result.shifts.map { entry in
            let day: Int = entry.shift.day
            let shiftStart: Int = entry.shift.start
            let shiftEnd: Int = entry.shift.start + entry.plan.length
            let first: Int = min(shiftStart, entry.plan.sleepStart)
            let last: Int = max(shiftEnd, entry.plan.sleepEnd)
            return Busy(start: ShiftRoster.date(ofMinute: first, day: day, today: today, calendar: calendar),
                        end: ShiftRoster.date(ofMinute: last, day: day, today: today, calendar: calendar))
        }
    }

    /// When an evening reminder set for `minute` on the day `day` days after `today` should fire:
    /// at that time when no shift or sleep window covers it; otherwise 1 hour after that sleep window
    /// ends, if that is still the same evening before 23:00; otherwise nil (it skips that day).
    public static func eveningReminderDate(minute: Int, day: Int, result: ShiftScheduleResult, today: Date,
                                           calendar: Calendar = .current) -> Date? {
        let planned: Date = ShiftRoster.date(ofMinute: minute, day: day, today: today, calendar: calendar)
        let stretches: [Busy] = busyStretches(result, today: today, calendar: calendar)
        var fire: Date = planned
        var moved = false
        // A moved time can land in the next stretch; a few rounds cover any roster.
        for _ in 0..<4 {
            guard let covering = stretches.first(where: { $0.start <= fire && fire < $0.end }) else { break }
            fire = covering.end.addingTimeInterval(TimeInterval(afterSleep * 60))
            moved = true
        }
        if stretches.contains(where: { $0.start <= fire && fire < $0.end }) { return nil }
        guard moved else { return planned }
        guard calendar.isDate(fire, inSameDayAs: planned),
              let cutoff = calendar.date(bySettingHour: latestMinute / 60, minute: latestMinute % 60, second: 0, of: planned),
              fire < cutoff else { return nil }
        return fire
    }

    /// The Three good things reminder for each of the next `reminderDays` days (today first), at the
    /// user's time or moved or skipped as `eveningReminderDate` says. Times already past are left out.
    public static func goodThingsReminderDates(minute: Int, result: ShiftScheduleResult, now: Date,
                                               calendar: Calendar = .current) -> [Date] {
        (0..<reminderDays).compactMap { day in
            guard let date = eveningReminderDate(minute: minute, day: day, result: result, today: now, calendar: calendar),
                  date > now else { return nil }
            return date
        }
    }

    /// True when the roster changes any evening reminder at `minute` in the next `reminderDays` days, so
    /// a plain daily repeat would fire during work or sleep.
    public static func rosterMovesReminder(minute: Int, result: ShiftScheduleResult, now: Date,
                                           calendar: Calendar = .current) -> Bool {
        (0..<reminderDays).contains { day in
            let planned: Date = ShiftRoster.date(ofMinute: minute, day: day, today: now, calendar: calendar)
            return eveningReminderDate(minute: minute, day: day, result: result, today: now, calendar: calendar) != planned
        }
    }

    /// The shift under way at `now` (its start passed, its end not yet), if any.
    public static func shiftInProgress(_ result: ShiftScheduleResult, now: Date,
                                       calendar: Calendar = .current) -> ScheduledShiftPlan? {
        result.shifts.first { entry in
            let start: Date = ShiftRoster.date(ofMinute: entry.shift.start, day: entry.shift.day, today: now, calendar: calendar)
            let end: Date = ShiftRoster.date(ofMinute: entry.shift.start + entry.plan.length, day: entry.shift.day,
                                             today: now, calendar: calendar)
            return start <= now && now < end
        }
    }

    // MARK: - B.7 The check-in's shift length from the roster

    /// The length band for a shift's minutes: 8 hours or less (under 9 hours), about 10 (under 11 hours),
    /// 12 or more (11 hours and over): the nearest of the check-in's three answers.
    public static func lengthBand(minutes: Int) -> ShiftLength {
        if minutes < 9 * 60 { return .upTo8 }
        if minutes < 11 * 60 { return .about10 }
        return .twelvePlus
    }

    /// The check-in's preselected length: from yesterday's roster times, if yesterday has a shift.
    public static func checkInLength(_ shifts: [RosterShift], today: DayKey) -> ShiftLength? {
        guard let s = ShiftRoster.shift(on: today.adding(days: -1), in: shifts) else { return nil }
        return lengthBand(minutes: ShiftSleepPlanner.shiftLength(start: s.start, end: s.end))
    }

    // MARK: - C.8 Day strain (renamed from "day score" in docs/SHIFTBLOOM-TRUST.md SB-02b)

    public static let dayStrain = "Day strain"
    public static let dayStrainExplanation = "Day strain is a 0 to 100 summary of your own check-ins. Higher means a tougher day, lower means a lighter one. It is a wellness summary, not a medical measure."
    public static let averageDayStrain = "Average day strain"
    public static let outlookBuilding = "Your day strain may be building"
    public static let whatIfLine = "Estimates of how one small change might shift your day strain, from research and your own check-ins."
    /// Shown under the "What goes in" heading, so the heading is not repeated (Android's how_1 has it inline).
    public static let outlookInput = "Only your own day strain, the 0 to 100 summary of your check-in answers."
    /// A change smaller than this, in whole points, is "about the same" (the same gap as Your month).
    public static let strainGap = 2

    /// "Your average day strain over your last 30 days of check-ins: 41."
    public static func whatIfAverage(_ score: Int) -> String {
        "Your average day strain over your last 30 days of check-ins: \(score)."
    }

    /// "Average day strain: 41, down 3 from the week before (lighter)", "..., up 3 from the week before
    /// (tougher)", "Average day strain: 41, about the same as the week before", or "Average day strain: 41".
    public static func weekAverage(_ score: Int, previous: Int?) -> String {
        let lead = "\(averageDayStrain): \(score)"
        guard let previous else { return lead }
        let change: Int = score - previous
        if abs(change) < strainGap { return lead + ", about the same as the week before" }
        return change < 0
            ? lead + ", down \(-change) from the week before (lighter)"
            : lead + ", up \(change) from the week before (tougher)"
    }

    // MARK: - D.13 Something short

    public static let oneMinuteLink = "Reset for 1 minute"

    // MARK: - E.16 The check-in description

    public static let checkInDescription = "A few quick questions about how you slept, how you feel and yesterday's shift."

    // MARK: - E.18 Outlook heads-up

    /// The days the heads-up looks at: today and the next 6.
    public static let headsUpDays = 7

    /// One line at the top of Outlook when My shifts has a run of nights or a quick return in the next 7 days.
    /// A night run comes first.
    public static func outlookHeadsUp(_ result: ShiftScheduleResult) -> String? {
        let window = 0..<headsUpDays
        if let run = result.nightRuns.first(where: { window.contains($0.firstDay) }) {
            return headsUpLine("\(run.nights) nights in a row")
        }
        if result.quickReturns.contains(where: { window.contains($0.toDay) }) {
            return headsUpLine("a short gap between shifts")
        }
        return nil
    }

    static func headsUpLine(_ what: String) -> String {
        "Heads-up: your shifts include \(what). This outlook is based on your check-ins only."
    }

    // MARK: - E.19 Surface the good stuff

    public static let pickUpRow = "Thinking of picking up a shift?"
    public static let widgetTip = "Tip: add the Next shift widget to your home screen to see your sleep window at a glance."
}

/// iOS keeps at most 64 pending local notifications per app. Every kind the app schedules has a documented
/// maximum here, and a test checks that they add up to less than 64.
public enum NotificationBudget {
    public static let iOSLimit = 64
    /// My shifts: caffeine and wind-down for yesterday's shift and each of the 14 strip days.
    public static let myShifts = 2 * ShiftRoster.reminderDays.count
    /// License and certification reminders, soonest first.
    public static let credentials = 12
    /// Three good things one-offs when the roster moves or skips an evening (the daily repeat otherwise).
    public static let goodThingsOneOffs = 7
    /// Daily check-in one-offs when the roster or time off moves or skips a morning (the daily repeat
    /// otherwise), docs/SHIFTBLOOM-TRUST.md SB-06b.
    public static let checkInOneOffs = 5
    /// One each: lunch break, break reminder, weekly recap, trial ending, streak reminder, the planner's
    /// caffeine and wind-down, and the Three good things daily repeat (counted although it never coexists
    /// with the one-offs). The morning check-in is counted in `checkInOneOffs`.
    public static let singles = 8

    public static var worstCase: Int { myShifts + credentials + goodThingsOneOffs + checkInOneOffs + singles }
}
