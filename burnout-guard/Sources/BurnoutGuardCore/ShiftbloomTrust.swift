import Foundation

// Shiftbloom's trust release (docs/SHIFTBLOOM-TRUST.md), nurse edition only: the always-free list,
// the access state and the screen the app opens on, the roster state and quiet reminders, the trial
// end date and the paywall's words, Time off and Simple mode wording, and the small copy pieces
// every screen reads. Written once here so each screen says the same thing, and unit-tested.

// MARK: - Shared helpers

public enum ShiftbloomTrust {
    /// "A", "A and B", "A, B and C" (no serial comma, as in the spec's examples).
    public static func joinNames(_ names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        default: return names.dropLast().joined(separator: ", ") + " and " + (names.last ?? "")
        }
    }

    /// The source row under a My shifts alert: "Source: Kubo et al., 2022" for one, else
    /// "Sources: Kubo et al., 2022 and Ruggiero, 2014".
    public static func sourcesRow(_ names: [String]) -> String {
        names.count <= 1 ? "Source: \(joinNames(names))" : "Sources: \(joinNames(names))"
    }

    // MARK: SB-01 Saved credentials renamed once

    /// Saved credential names written with the British spelling that the app itself suggested.
    public static let credentialNameFixes: [String: String] = [
        "RN licence": "RN license",
        "LPN/LVN licence": "LPN/LVN license"
    ]

    /// The US spelling for a name the app once suggested, exactly; any other text is left alone.
    public static func migratedCredentialName(_ name: String) -> String {
        credentialNameFixes[name] ?? name
    }

    // MARK: Dates

    /// A medium date without the year ("Dec 18"), with the year ("Dec 18, 2027") when `withYear`.
    public static func shortDate(_ day: DayKey, withYear: Bool, locale: Locale = .current,
                                 calendar: Calendar = .current) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.setLocalizedDateFormatFromTemplate(withYear ? "yMMMd" : "MMMd")
        return f.string(from: day.date(in: calendar))
    }

    /// The paywall's dates: without the year, with it when it differs from this year.
    public static func paywallDate(_ day: DayKey, today: DayKey, locale: Locale = .current,
                                   calendar: Calendar = .current) -> String {
        shortDate(day, withYear: day.year != today.year, locale: locale, calendar: calendar)
    }
}

// MARK: - 0.1 The always-free list (SB-04 and SB-08)

/// One thing that stays free in Shiftbloom without a plan. Declaration order is display order.
public enum FreeFeature: String, CaseIterable, Sendable, Identifiable {
    case checkIn, hardShift, goodThings, roster, licenses, history, settings, exportDelete

    public var id: String { rawValue }

    /// The words in the paywall's always-free line.
    public var label: String {
        switch self {
        case .checkIn: return "the daily check-in"
        case .hardShift: return "After a hard shift"
        case .goodThings: return "Three good things"
        case .roster: return "your roster"
        case .licenses: return "your license list"
        case .history: return "your history"
        case .settings: return "Settings"
        case .exportDelete: return "export and delete"
        }
    }

    /// The row titles on the "Your Shiftbloom" home. Export and delete are two rows.
    public var homeRows: [String] {
        switch self {
        case .checkIn: return ["Today's check-in"]
        case .hardShift: return ["After a hard shift"]
        case .goodThings: return ["Three good things"]
        case .roster: return ["My shifts"]
        case .licenses: return ["My license and certifications"]
        case .history: return ["Your history"]
        case .settings: return ["Settings"]
        case .exportDelete: return [YourShiftbloomCopy.exportRow, YourShiftbloomCopy.deleteRow]
        }
    }

    /// True where the free screen is read-only (0.1): the roster, the license list and history.
    public var readOnly: Bool {
        self == .roster || self == .licenses || self == .history
    }
}

public enum ShiftbloomFree {
    /// The default list. The owner can change it here; the paywall line and the home both read it.
    public static let features: [FreeFeature] = FreeFeature.allCases

    /// "Always free in Shiftbloom: the daily check-in, ..., and export and delete."
    public static var alwaysFreeLine: String {
        let labels: [String] = features.map(\.label)
        let list: String
        switch labels.count {
        case 0: list = ""
        case 1: list = labels[0]
        case 2: list = labels[0] + " and " + labels[1]
        default: list = labels.dropLast().joined(separator: ", ") + ", and " + (labels.last ?? "")
        }
        return "Always free in Shiftbloom: \(list)."
    }
}

// MARK: - 0.2 Access state (SB-04)

public enum AccessState: String, CaseIterable, Sendable {
    case active, trial, trialEnded, lapsed, neverSubscribed, offline

    /// Without a plan: the "Your Shiftbloom" home opens.
    public var hasAccess: Bool { self == .active || self == .trial }

    /// A nurse on a ward with no signal keeps her app this long after the last confirmed access.
    public static let offlineGrace: TimeInterval = 72 * 3600

    /// `entitlement` is nil when the store could not be asked. `inTrial`: the current transaction is an
    /// introductory offer. A debug bypass counts as active.
    public static func resolve(entitlement: Bool?, inTrial: Bool = false, everHadAccess: Bool,
                               lastAccessWasTrial: Bool, lastConfirmedAt: Date?, now: Date,
                               debugBypass: Bool = false) -> AccessState {
        if debugBypass { return .active }
        switch entitlement {
        case .some(true):
            return inTrial ? .trial : .active
        case .none:
            if let last = lastConfirmedAt, now.timeIntervalSince(last) <= offlineGrace, now >= last {
                return .active
            }
            return .offline
        case .some(false):
            guard everHadAccess else { return .neverSubscribed }
            return lastAccessWasTrial ? .trialEnded : .lapsed
        }
    }
}

/// The words on the "Your Shiftbloom" home (SB-04).
public enum YourShiftbloomCopy {
    public static let title = "Your Shiftbloom"
    public static let freeHeading = "Still free"
    public static let seePlans = "See plans"
    public static let tryAgain = "Try again"
    public static let exportRow = "Export my data"
    public static let deleteRow = "Delete all my data"
    public static let readOnlyLine = "Editing is part of a Shiftbloom plan."

    /// The one status line under the title, or nil with access.
    public static func status(_ state: AccessState) -> String? {
        switch state {
        case .trialEnded: return "Your free trial has ended. Your data is still here, on this phone."
        case .lapsed: return "Your subscription has ended. Your data is still here, on this phone."
        case .neverSubscribed: return "Your data is here, on this phone. These stay free."
        case .offline:
            return "We couldn't check your subscription. Connect to the internet and tap Try again. Everything below still works."
        case .active, .trial: return nil
        }
    }

    /// Every row title, in order.
    public static var rows: [String] { ShiftbloomFree.features.flatMap(\.homeRows) }
}

// MARK: - SB-04 The screen the app opens on

public enum RootRoute: String, Sendable {
    case onboarding, loading, main, freeLook, snapshot, planPaywall, firstCheckIn
    /// Nurse app without access: the "Your Shiftbloom" home.
    case yourShiftbloom
    /// Burnout Guard without access: the bare paywall, as before.
    case paywall

    /// The branch order of RootView. `isNurse` false keeps Burnout Guard's routing exactly.
    /// The general app passes `access` from its own `hasAccess` (active or neverSubscribed).
    public static func resolve(hasOnboarded: Bool, isLoading: Bool, access: AccessState, freeLook: Bool,
                               showsSnapshot: Bool, snapshotStage: String?, hasCheckIns: Bool,
                               isNurse: Bool = true) -> RootRoute {
        if !hasOnboarded { return .onboarding }
        if isLoading { return .loading }
        if access.hasAccess { return .main }
        if freeLook { return .freeLook }
        // Trial ended, lapsed or offline: the home at once, so Export and Delete are always two taps away.
        // Only a nurse who never subscribed goes through the snapshot and the first check-in first.
        if isNurse && access != .neverSubscribed { return .yourShiftbloom }
        if showsSnapshot { return .snapshot }
        if snapshotStage == "plan" { return .planPaywall }
        if !hasCheckIns { return .firstCheckIn }
        return isNurse ? .yourShiftbloom : .paywall
    }
}

// MARK: - 0.3 Roster state (SB-06)

public enum RosterState: String, Sendable {
    case working, sleeping, off

    /// `result` is ShiftRoster.reminderSchedule(today, commute), so yesterday's shift is in it.
    /// Working: a shift has started and not ended. Sleeping: anywhere else inside a busy stretch (the shift's
    /// planned sleep window, and the trip home and wind-down that join the two), so the quiet window for
    /// reminders and this state can never disagree. Off: anything else, and always with no roster.
    public static func at(result: ShiftScheduleResult, now: Date, calendar: Calendar = .current) -> RosterState {
        if FirstWeek.shiftInProgress(result, now: now, calendar: calendar) != nil { return .working }
        let busy: [FirstWeek.Busy] = FirstWeek.busyStretches(result, today: now, calendar: calendar)
        if busy.contains(where: { $0.start <= now && now < $0.end }) { return .sleeping }
        return .off
    }
}

// MARK: - 0.4 Reminder classes (SB-06b and SB-10)

public enum ReminderClass: String, Sendable {
    /// License and certification, trial ending, backup: always fire.
    case essential
    /// Break, lunch, the planner's and My shifts' caffeine and wind-down: keep their time, quiet on time off.
    case userTimed
    /// Daily check-in, streak, Three good things, weekly recap: moved or skipped by the roster, quiet on time off.
    case nonUrgent

    /// True when this class fires on a time-off day.
    public var firesOnTimeOff: Bool { self == .essential }
}

public enum QuietReminders {
    /// The days ahead the daily check-in is planned one at a time when the roster moves it.
    public static let checkInDays = NotificationBudget.checkInOneOffs

    /// When a non-urgent reminder planned for `minute` on the day `day` days after `today` fires: the
    /// existing evening rule (FirstWeek.eveningReminderDate). Nil when it skips that day.
    public static func fireDate(minute: Int, day: Int, result: ShiftScheduleResult, today: Date,
                                calendar: Calendar = .current) -> Date? {
        FirstWeek.eveningReminderDate(minute: minute, day: day, result: result, today: today, calendar: calendar)
    }

    /// The reminder for each of the next `days` days (today first), moved or skipped, leaving out times
    /// already past and days inside `timeOff`.
    public static func dates(minute: Int, result: ShiftScheduleResult, now: Date, days: Int,
                             timeOff: [TimeOffRange] = [], calendar: Calendar = .current) -> [Date] {
        (0..<max(days, 0)).compactMap { day in
            guard let date = fireDate(minute: minute, day: day, result: result, today: now, calendar: calendar),
                  date > now,
                  !TimeOffRange.contains(DayKey(date, calendar: calendar), in: timeOff) else { return nil }
            return date
        }
    }

    /// The days ahead a Time off range replaces the daily repeat (SB-10): "while a range is in the next 7 days".
    public static let timeOffDays = 7

    /// True when a plain daily repeat at `minute` would be wrong: the roster moves or skips one in the next
    /// `days` days, or one of the next `max(days, timeOffDays)` days is time off.
    public static func rosterMoves(minute: Int, result: ShiftScheduleResult, now: Date, days: Int,
                                   timeOff: [TimeOffRange] = [], timeOffDays: Int = 0,
                                   calendar: Calendar = .current) -> Bool {
        let offAhead: Bool = (0..<max(days, timeOffDays, 0)).contains { day in
            let planned: Date = ShiftRoster.date(ofMinute: minute, day: day, today: now, calendar: calendar)
            return TimeOffRange.contains(DayKey(planned, calendar: calendar), in: timeOff)
        }
        if offAhead { return true }
        return (0..<max(days, 0)).contains { day in
            let planned: Date = ShiftRoster.date(ofMinute: minute, day: day, today: now, calendar: calendar)
            return fireDate(minute: minute, day: day, result: result, today: now, calendar: calendar) != planned
        }
    }

    /// The weekly recap on the next Sunday at `minute` (today counts when that time is still ahead): the
    /// planned date, the moved one, or nil when it skips (or that Sunday is time off).
    public static func weeklyRecapDate(minute: Int, result: ShiftScheduleResult, now: Date,
                                       timeOff: [TimeOffRange] = [], calendar: Calendar = .current) -> (planned: Date, fire: Date?)? {
        for day in 0..<8 {
            let planned: Date = ShiftRoster.date(ofMinute: minute, day: day, today: now, calendar: calendar)
            guard calendar.component(.weekday, from: planned) == 1, planned > now else { continue }
            if TimeOffRange.contains(DayKey(planned, calendar: calendar), in: timeOff) { return (planned, nil) }
            return (planned, fireDate(minute: minute, day: day, result: result, today: now, calendar: calendar))
        }
        return nil
    }
}

// MARK: - SB-06a Words with the device's time

public enum ReminderCopy {
    /// "Remind me at 12:30 PM"
    public static func remindAt(_ time: String) -> String { "Remind me at \(time)" }
    /// "Reminder set for 12:30 PM."
    public static func reminderSet(_ time: String) -> String { "Reminder set for \(time)." }
    /// "Couldn't set a reminder. It may be past 12:30 PM, or notifications are turned off."
    public static func reminderFailed(_ time: String) -> String {
        "Couldn't set a reminder. It may be past \(time), or notifications are turned off."
    }
    /// "A note on Sundays at 6:00 PM to look back at your week in Trends."
    public static func weeklyRecapFooter(_ time: String) -> String {
        "A note on Sundays at \(time) to look back at your week in Trends."
    }
    /// "At 9:00 AM, 90, 30 and 7 days before."
    public static func licenseRemindersLine(_ time: String) -> String {
        "At \(time), 90, 30 and 7 days before."
    }
}

// MARK: - SB-02b No "likely" about the user's own numbers

/// The words for estimates made from the user's own check-ins (What if, Outlook). Shiftbloom gives the range
/// without "likely", as the Android app does; Burnout Guard keeps its words. `nurse` is the edition.
public enum OwnNumbersCopy {
    /// "With this change: about 38 (between 33 and 42)." Burnout Guard: "... (likely between 33 and 42)."
    public static func whatIfAfter(about: Int, low: Int, high: Int, nurse: Bool) -> String {
        let between: String = nurse ? "between" : "likely between"
        return "With this change: about \(about) (\(between) \(min(low, high)) and \(max(low, high)))."
    }

    /// What if's note when the estimate leans on studies.
    public static func whatIfResearchNote(nurse: Bool) -> String {
        let lead = "Studies measured short breaks or breathing practice against fatigue or stress, not this score, so the estimate assumes the effect on you is somewhere between none and the size seen in studies"
        return lead + (nurse ? ", with about half as the middle guess." : ", most likely about half.")
    }

    /// The Outlook day's tag: "Probably heavier" in Shiftbloom, "Likely heavier" in Burnout Guard,
    /// "Could be heavier", or nil on an ordinary day.
    public static func outlookTag(_ tag: DayTag, nurse: Bool) -> String? {
        switch tag {
        case .likelyHeavier: return nurse ? "Probably heavier" : "Likely heavier"
        case .possiblyHeavier: return "Could be heavier"
        case .none: return nil
        }
    }
}

// MARK: - SB-03 The privacy promise

public extension ShiftbloomGrowth {
    /// Under the welcome line, and the paywall's second line.
    static let privacyLine = "Your answers never leave this phone. No account. Your employer can't see them."
}

public enum PrivacyCopy {
    /// Settings > Privacy footer in Shiftbloom.
    public static let settingsFooter = "The app only downloads updated research content and checks for updates. Nothing you enter is sent."
    /// The platform line after it: purchases are a network call the sentence above doesn't cover.
    public static let purchasesIOS = "Purchases go through the App Store."
    public static let teamRow = "Bring Shiftbloom to your team"
    public static let teamFooter = "Want this for your unit?"
    public static let teamEmail = "Email us"

    /// The whole footer as it reads: "Want this for your unit? Email us." ("Email us" is the link).
    public static var teamFooterLine: String { "\(teamFooter) \(teamEmail)." }
}

// MARK: - SB-08 The trial end date and the paywall's words

public enum TrialUnit: String, Sendable { case day, week, month, year }

public enum TrialOffer {
    /// The last free day: `start` plus the free phase. Nil for a period of zero or less.
    public static func endDay(start: DayKey, unit: TrialUnit, value: Int) -> DayKey? {
        guard value > 0 else { return nil }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let component: Calendar.Component
        switch unit {
        case .day: component = .day
        case .week: component = .weekOfYear
        case .month: component = .month
        case .year: component = .year
        }
        guard let end = utc.date(byAdding: component, value: value, to: start.date(in: utc)) else { return nil }
        return DayKey(end, calendar: utc)
    }

    /// The trial-ending reminder: 2 days before the end.
    public static func reminderDay(start: DayKey, end: DayKey) -> DayKey {
        max(start, end.adding(days: -2))
    }

    /// The trial length in days, for the title ("7 days").
    public static func days(start: DayKey, unit: TrialUnit, value: Int) -> Int? {
        endDay(start: start, unit: unit, value: value).map { $0.days(since: start) }
    }
}

public enum PaywallPlatform: Sendable { case ios, android }
public enum PaywallPeriod: Sendable { case year, month }

public enum PaywallCopy {
    public static let personalTitle = "Your 12-week plan is ready"
    /// Shown when the offer has no free phase and there is no map result yet.
    public static let plainTitle = "Shiftbloom plans"

    /// "Try Shiftbloom free for 7 days" ("1 day" for one).
    public static func trialTitle(days: Int) -> String {
        "Try Shiftbloom free for \(days == 1 ? "1 day" : "\(days) days")"
    }

    /// The nurse paywall's four benefits.
    public static let benefits: [String] = [
        "Sleep planned around every shift",
        "Should I pick up this shift? Hours and pay",
        "License and CE reminders",
        "Your 12-week plan, a minute at a time"
    ]

    public static let loadingPrices = "Loading prices..."
    public static let pricesFailed = "Prices couldn't be loaded. Check your connection and try again."
    public static let tryAgain = "Try again"

    public static let timelineToday = "Today: full access, free."

    /// "Dec 16: we remind you the trial is ending."
    public static func timelineReminder(_ date: String) -> String {
        "\(date): we remind you the trial is ending."
    }

    /// "Dec 18: your subscription starts at $49.99 a year unless you cancel before then."
    public static func timelineEnd(_ date: String, price: String, period: PaywallPeriod) -> String {
        "\(date): your subscription starts at \(price) \(per(period)) unless you cancel before then."
    }

    /// The terms under the buttons. `end` is nil when the offer has no free phase.
    public static func terms(price: String, end: String?, period: PaywallPeriod, platform: PaywallPlatform) -> String {
        let renew: String = platform == .ios ? "in your Apple ID settings" : "in Google Play"
        guard let end else { return "\(price) \(per(period)), renewing until you cancel \(renew)." }
        let notice: String = platform == .ios ? "at least 24 hours" : "at least a day"
        return "Free until \(end). Then \(price) \(per(period)), renewing until you cancel \(renew). Cancel \(notice) before \(end) and you won't be charged."
    }

    static func per(_ period: PaywallPeriod) -> String { period == .year ? "a year" : "a month" }
}

// MARK: - SB-10 Simple mode and Time off

public enum TimeOffCopy {
    public static let simpleMode = "Simple mode"
    public static let simpleModeFooter = "Hide the plant, points and streak."
    public static let simpleOffer = "Prefer it simpler? You can hide the plant and points."
    public static let keepIt = "Keep it"
    public static let hideThem = "Hide them"
    public static let row = "Time off"
    public static let footer = "Pause your streak and quiet reminders while you're away. License reminders stay on."
    public static let from = "From"
    public static let to = "To"
    public static let save = "Save"
    public static let endNow = "End time off now"

    /// "Time off from Dec 20 to Jan 10. Your streak is paused and reminders are quiet."
    /// Dates show without the year, unless one is more than about half a year from today.
    public static func todayLine(_ range: TimeOffRange, today: DayKey, locale: Locale = .current,
                                 calendar: Calendar = .current) -> String {
        let ambiguous: Bool = abs(range.start.days(since: today)) > 180 || abs(range.end.days(since: today)) > 180
        let from: String = ShiftbloomTrust.shortDate(range.start, withYear: ambiguous, locale: locale, calendar: calendar)
        let to: String = ShiftbloomTrust.shortDate(range.end, withYear: ambiguous, locale: locale, calendar: calendar)
        return "Time off from \(from) to \(to). Your streak is paused and reminders are quiet."
    }
}

// MARK: - SB-02b Check-in tiles

/// The answer words for the check-in's 1 to 5 scales, shared by the check-in and the Today tiles.
public enum CheckInWords {
    public static let sleep = ["Very poorly", "Poorly", "Okay", "Well", "Very well"]
    public static let energy = ["Drained", "Low", "Okay", "Good", "Full"]
    public static let mood = ["Very low", "Low", "Okay", "Good", "Great"]

    /// The word for an answer from 1 to 5, or "" outside it.
    public static func word(_ words: [String], _ value: Int) -> String {
        words.indices.contains(value - 1) ? words[value - 1] : ""
    }

    /// "4 of 5"
    public static func tileValue(_ value: Int) -> String { "\(value) of 5" }

    /// "Energy, 4 of 5, Good"
    public static func accessibilityLabel(title: String, value: Int, words: [String]) -> String {
        "\(title), \(value) of 5, \(word(words, value))"
    }
}
