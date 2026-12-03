import Foundation

/// What tapping the nudge offers to do.
public enum NudgeAction: String, Codable, Sendable {
    case breathing
    case lunchReminder
    /// Nurse edition: a one-off reminder a few hours from now to take a break on shift.
    case breakReminder
    case planTimeOff
    case none
}

/// The single gentle suggestion shown for a day.
public struct Nudge: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let body: String
    /// Plain-language description of what the user's own check-ins showed.
    public let reason: String
    public let action: NudgeAction
    /// True when the nudge should also show the "more support" resources.
    public let showsSupport: Bool

    public init(id: String, title: String, body: String, reason: String,
                action: NudgeAction, showsSupport: Bool = false) {
        self.id = id
        self.title = title
        self.body = body
        self.reason = reason
        self.action = action
        self.showsSupport = showsSupport
    }
}

public enum NudgeEngine {
    /// Picks exactly one nudge for the day from the highest-priority pattern,
    /// avoiding anything shown in the last few days where possible.
    public static func nudge(for report: TrendReport, recentNudgeIDs: [String] = []) -> Nudge {
        let pattern = report.patterns.first ?? .steady
        let options = candidates(for: pattern)
        if let fresh = options.first(where: { !recentNudgeIDs.contains($0.id) }) {
            return fresh
        }
        let rotation = abs(report.today.days(since: DayKey(year: 2024, month: 1, day: 1)))
        return options[rotation % options.count]
    }

    /// Every nudge that can be shown for `pattern`, worded for `edition`.
    static func candidates(for pattern: TrendPattern, edition: Edition = Edition.current) -> [Nudge] {
        let base = baseCandidates(for: pattern)
        return edition == .nurse ? base.map(forNurses) : base
    }

    /// Nurse wording: shifts are not 9 to 5, so "lunch" becomes a meal break on
    /// shift, and the 12:30 reminder becomes a reminder a few hours from now.
    private static func forNurses(_ n: Nudge) -> Nudge {
        guard let (title, body) = nurseOverrides[n.id] else { return n }
        return Nudge(id: n.id, title: title, body: body, reason: n.reason,
                     action: n.action == .lunchReminder ? .breakReminder : n.action, showsSupport: n.showsSupport)
    }

    private static let nurseOverrides: [String: (String, String)] = [
        "sleep.lunch": ("Go easy on today", "Short on sleep, a real break on shift matters more than usual. Take your meal break away from the floor, even for 15 minutes."),
        "strain.lunch": ("Take your meal break", "Step off the unit for your break today. A real break tends to pay back the time it takes."),
        "recovery.lunch": ("Claim a small break today", "If a full day off isn't possible yet, start with a real meal break on your next shift. Small pauses still count as recovery."),
        "baseline.lunch": ("Take your meal break", "Heavier weeks are when breaks get skipped. Hold on to your meal break on your next shift."),
        "energy.lunch": ("Refuel properly", "Give yourself an unhurried meal away from the floor. Food, water and a few minutes of quiet all help on low-energy days."),
        "steady.lunch": ("Keep your meal break", "Step away from the unit for your break on your next shift. Routine breaks are what keep steady weeks steady."),
    ]

    private static func baseCandidates(for pattern: TrendPattern) -> [Nudge] {
        switch pattern {
        case .poorSleepStreak(let nights):
            let reason = "You've logged \(nights) rough nights of sleep in a row."
            return [
                Nudge(id: "sleep.breathe", title: "Two slow minutes",
                      body: "A short stretch of slow breathing can help your body shift out of high alert. Try it now, or save it for before bed tonight.",
                      reason: reason, action: .breathing),
                Nudge(id: "sleep.winddown", title: "Protect tonight's wind-down",
                      body: "Pick a time tonight to put work down, and keep the 30 minutes after it for yourself. Dim the lights, skip the inbox.",
                      reason: reason, action: .none),
                Nudge(id: "sleep.lunch", title: "Go easy on today",
                      body: "Short on sleep, a real midday pause matters more than usual. Step away from your work for lunch, even for 15 minutes.",
                      reason: reason, action: .lunchReminder)
            ]
        case .lowMoodWeek(let days):
            let reason = "Your mood has been on the low side for \(days) of the last 7 days."
            return [
                Nudge(id: "mood.connect", title: "Reach out to one person",
                      body: "A short message or call with someone you trust can lighten a heavy week. It doesn't have to be about work.",
                      reason: reason, action: .none, showsSupport: true),
                Nudge(id: "mood.breathe", title: "A minute for yourself",
                      body: "Before the day picks up, take one unhurried minute of slow breathing. Nothing to fix, just a pause.",
                      reason: reason, action: .breathing, showsSupport: true)
            ]
        case .risingStrain:
            let reason = "Your check-ins have been trending tougher across the past week."
            return [
                Nudge(id: "strain.breathe", title: "Pause before the next thing",
                      body: "Try a minute of slow breathing between tasks today. Longer exhales are a simple way to tell your body it can ease off.",
                      reason: reason, action: .breathing),
                Nudge(id: "strain.lunch", title: "Take your lunch break",
                      body: "Step away from your desk, unit, or screen for lunch today. A real break tends to pay back the time it takes.",
                      reason: reason, action: .lunchReminder),
                Nudge(id: "strain.pto", title: "Look at your calendar",
                      body: "When weeks keep getting heavier, time off rarely appears on its own. Consider putting a day off on the calendar now.",
                      reason: reason, action: .planTimeOff)
            ]
        case .decliningRecovery(let downtimeDays, let checkIns):
            let reason = "You've had real downtime on \(downtimeDays) of your last \(checkIns) check-ins."
            return [
                Nudge(id: "recovery.pto", title: "Is it time for a day off?",
                      body: "Recovery days have been thin lately. If PTO is available to you, consider requesting a day, even one a few weeks out.",
                      reason: reason, action: .planTimeOff),
                Nudge(id: "recovery.lunch", title: "Claim a small break today",
                      body: "If a full day off isn't possible yet, start with lunch away from work. Small pauses still count as recovery.",
                      reason: reason, action: .lunchReminder),
                Nudge(id: "recovery.evening", title: "Block one hour tonight",
                      body: "Choose one hour this evening with no work and no obligations, and guard it like an appointment.",
                      reason: reason, action: .none)
            ]
        case .strainAboveBaseline:
            let reason = "This week has been heavier than your usual over the past month."
            return [
                Nudge(id: "baseline.lunch", title: "Take your lunch break",
                      body: "Heavier weeks are when breaks get skipped. Hold on to today's lunch break.",
                      reason: reason, action: .lunchReminder),
                Nudge(id: "baseline.breathe", title: "One slow minute",
                      body: "Take a minute of slow breathing before your next stretch of work.",
                      reason: reason, action: .breathing)
            ]
        case .lowEnergyStreak(let days):
            let reason = "Your energy has been low for \(days) days in a row."
            return [
                Nudge(id: "energy.lunch", title: "Refuel properly today",
                      body: "Give yourself an unhurried lunch away from work. Food, daylight, and a few minutes of movement all help on low-energy days.",
                      reason: reason, action: .lunchReminder),
                Nudge(id: "energy.pto", title: "Check your time-off balance",
                      body: "Several low-energy days in a row can be a sign your tank needs more than a night to refill. Consider planning a day off.",
                      reason: reason, action: .planTimeOff)
            ]
        case .nightShiftRun(let nights):
            let reason = "You've worked \(nights) night shifts in a row."
            return [
                Nudge(id: "night.sleep", title: "Protect your daytime sleep",
                      body: "Make your room dark, cool and quiet, and keep your phone out of reach for the first few hours. A short wind-down on the way home helps too.",
                      reason: reason, action: .none),
                Nudge(id: "night.breathe", title: "Two slow minutes before sleep",
                      body: "Slow breathing can help your body shift out of work mode after a night shift. Try it before you sleep today.",
                      reason: reason, action: .breathing),
                Nudge(id: "night.switch", title: "Plan the switch back",
                      body: "After a run of nights, a short nap and an earlier bedtime the next day can help you get back to days.",
                      reason: reason, action: .none)
            ]
        case .missedBreaks(let missed, let shifts):
            let reason = "You missed your meal break on \(missed) of your last \(shifts) shifts."
            return [
                Nudge(id: "breaks.claim", title: "Claim your break",
                      body: "On your next shift, ask a colleague to cover you for 15 minutes, and offer the same in return. Breaks are easier to take when the team takes them together.",
                      reason: reason, action: .breakReminder),
                Nudge(id: "breaks.food", title: "Pack food you can grab",
                      body: "When a full break isn't possible, food and water you can reach quickly help you get through. Pack something before your next shift.",
                      reason: reason, action: .none)
            ]
        case .longShiftRun(let shifts):
            let reason = "You've worked \(shifts) shifts of 12 hours or more in the last week."
            return [
                Nudge(id: "long.between", title: "Guard the time between shifts",
                      body: "After long shifts, protect what's left of the day: a real meal, some daylight, and an early wind-down.",
                      reason: reason, action: .none),
                Nudge(id: "long.dayoff", title: "A day that's truly off",
                      body: "Several long shifts in a week add up. If you can, keep your next day off free of extra shifts and errands.",
                      reason: reason, action: .planTimeOff),
                Nudge(id: "long.breathe", title: "A minute to come down",
                      body: "After a long shift, a minute of slow breathing can help you switch off before you sleep.",
                      reason: reason, action: .breathing)
            ]
        case .improving:
            let reason = "Your check-ins have been getting lighter this week."
            return [
                Nudge(id: "improving.keep", title: "Something is working",
                      body: "Take a second to notice what's been different this week, so you can keep it when things get busy again.",
                      reason: reason, action: .none),
                Nudge(id: "improving.breathe", title: "Bank a calm minute",
                      body: "Good weeks are the easiest time to build a habit. Try a minute of slow breathing today.",
                      reason: reason, action: .breathing)
            ]
        case .steady:
            let reason = "Nothing in your recent check-ins stands out."
            return [
                Nudge(id: "steady.lunch", title: "Keep your lunch break",
                      body: "Step away from work for lunch today. Routine breaks are what keep steady weeks steady.",
                      reason: reason, action: .lunchReminder),
                Nudge(id: "steady.breathe", title: "A minute of slow breathing",
                      body: "Take one unhurried minute before the day speeds up.",
                      reason: reason, action: .breathing),
                Nudge(id: "steady.outside", title: "Get some daylight",
                      body: "If you can, spend a few minutes outside today. A short walk between tasks is plenty.",
                      reason: reason, action: .none),
                Nudge(id: "steady.plan", title: "Put something restful on the calendar",
                      body: "Time off is easier to take when it's planned ahead. Is there a day in the next couple of months you could claim?",
                      reason: reason, action: .planTimeOff)
            ]
        }
    }
}
