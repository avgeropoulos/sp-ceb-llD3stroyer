package com.burnoutguard.core

import kotlin.math.abs

/**
 * What tapping the nudge offers to do.
 *
 * [rawValue] is the name used in stored and exported data. It matches the iOS app.
 */
enum class NudgeAction(val rawValue: String) {
    BREATHING("breathing"),
    LUNCH_REMINDER("lunchReminder"),
    /** Nurse edition: a one-off reminder a few hours from now to take a break on shift. */
    BREAK_REMINDER("breakReminder"),
    PLAN_TIME_OFF("planTimeOff"),
    NONE("none");

    companion object {
        fun fromRawValue(rawValue: String): NudgeAction? = entries.firstOrNull { it.rawValue == rawValue }
    }
}

/** The single gentle suggestion shown for a day. */
data class Nudge(
    val id: String,
    val title: String,
    val body: String,
    /** Plain-language description of what the user's own check-ins showed. */
    val reason: String,
    val action: NudgeAction,
    /** True when the nudge should also show the "more support" resources. */
    val showsSupport: Boolean = false,
)

object NudgeEngine {
    /**
     * Picks exactly one nudge for the day from the highest-priority pattern,
     * avoiding anything shown in the last few days where possible.
     */
    fun nudge(report: TrendReport, recentNudgeIds: List<String> = emptyList()): Nudge {
        val pattern = report.patterns.firstOrNull() ?: TrendPattern.Steady
        val options = candidates(pattern)
        val fresh = options.firstOrNull { it.id !in recentNudgeIds }
        if (fresh != null) return fresh
        val rotation = abs(report.today.daysSince(DayKey(year = 2024, month = 1, day = 1)))
        return options[rotation % options.size]
    }

    /** Every nudge that can be shown for [pattern], in the order they are offered, worded for [edition]. */
    fun candidates(pattern: TrendPattern, edition: Edition = Edition.current): List<Nudge> =
        if (edition == Edition.NURSE) baseCandidates(pattern).map(::forNurses) else baseCandidates(pattern)

    /**
     * Nurse wording: shifts are not 9 to 5, so "lunch" becomes a meal break on
     * shift, and the 12:30 reminder becomes a reminder a few hours from now.
     */
    private fun forNurses(n: Nudge): Nudge = NURSE_OVERRIDES[n.id]?.let { (title, body) ->
        n.copy(title = title, body = body, action = if (n.action == NudgeAction.LUNCH_REMINDER) NudgeAction.BREAK_REMINDER else n.action)
    } ?: n

    private val NURSE_OVERRIDES: Map<String, Pair<String, String>> = mapOf(
        "sleep.lunch" to ("Go easy on today" to "Short on sleep, a real break on shift matters more than usual. Take your meal break away from the floor, even for 15 minutes."),
        "strain.lunch" to ("Take your meal break" to "Step off the unit for your break today. A real break tends to pay back the time it takes."),
        "recovery.lunch" to ("Claim a small break today" to "If a full day off isn't possible yet, start with a real meal break on your next shift. Small pauses still count as recovery."),
        "baseline.lunch" to ("Take your meal break" to "Heavier weeks are when breaks get skipped. Hold on to your meal break on your next shift."),
        "energy.lunch" to ("Refuel properly" to "Give yourself an unhurried meal away from the floor. Food, water and a few minutes of quiet all help on low-energy days."),
        "steady.lunch" to ("Keep your meal break" to "Step away from the unit for your break on your next shift. Routine breaks are what keep steady weeks steady."),
    )

    private fun baseCandidates(pattern: TrendPattern): List<Nudge> = when (pattern) {
        is TrendPattern.PoorSleepStreak -> {
            val reason = "You've logged ${pattern.nights} rough nights of sleep in a row."
            listOf(
                Nudge(
                    id = "sleep.breathe", title = "Two slow minutes",
                    body = "A short stretch of slow breathing can help your body shift out of high alert. Try it now, or save it for before bed tonight.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
                Nudge(
                    id = "sleep.winddown", title = "Protect tonight's wind-down",
                    body = "Pick a time tonight to put work down, and keep the 30 minutes after it for yourself. Dim the lights, skip the inbox.",
                    reason = reason, action = NudgeAction.NONE,
                ),
                Nudge(
                    id = "sleep.lunch", title = "Go easy on today",
                    body = "Short on sleep, a real midday pause matters more than usual. Step away from your work for lunch, even for 15 minutes.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
            )
        }

        is TrendPattern.LowMoodWeek -> {
            val reason = "Your mood has been on the low side for ${pattern.days} of the last 7 days."
            listOf(
                Nudge(
                    id = "mood.connect", title = "Reach out to one person",
                    body = "A short message or call with someone you trust can lighten a heavy week. It doesn't have to be about work.",
                    reason = reason, action = NudgeAction.NONE, showsSupport = true,
                ),
                Nudge(
                    id = "mood.breathe", title = "A minute for yourself",
                    body = "Before the day picks up, take one unhurried minute of slow breathing. Nothing to fix, just a pause.",
                    reason = reason, action = NudgeAction.BREATHING, showsSupport = true,
                ),
            )
        }

        is TrendPattern.RisingStrain -> {
            val reason = "Your check-ins have been trending tougher across the past week."
            listOf(
                Nudge(
                    id = "strain.breathe", title = "Pause before the next thing",
                    body = "Try a minute of slow breathing between tasks today. Longer exhales are a simple way to tell your body it can ease off.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
                Nudge(
                    id = "strain.lunch", title = "Take your lunch break",
                    body = "Step away from your desk, unit, or screen for lunch today. A real break tends to pay back the time it takes.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
                Nudge(
                    id = "strain.pto", title = "Look at your calendar",
                    body = "When weeks keep getting heavier, time off rarely appears on its own. Consider putting a day off on the calendar now.",
                    reason = reason, action = NudgeAction.PLAN_TIME_OFF,
                ),
            )
        }

        is TrendPattern.DecliningRecovery -> {
            val reason = "You've had real downtime on ${pattern.downtimeDays} of your last ${pattern.checkIns} check-ins."
            listOf(
                Nudge(
                    id = "recovery.pto", title = "Is it time for a day off?",
                    body = "Recovery days have been thin lately. If PTO is available to you, consider requesting a day, even one a few weeks out.",
                    reason = reason, action = NudgeAction.PLAN_TIME_OFF,
                ),
                Nudge(
                    id = "recovery.lunch", title = "Claim a small break today",
                    body = "If a full day off isn't possible yet, start with lunch away from work. Small pauses still count as recovery.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
                Nudge(
                    id = "recovery.evening", title = "Block one hour tonight",
                    body = "Choose one hour this evening with no work and no obligations, and guard it like an appointment.",
                    reason = reason, action = NudgeAction.NONE,
                ),
            )
        }

        is TrendPattern.StrainAboveBaseline -> {
            val reason = "This week has been heavier than your usual over the past month."
            listOf(
                Nudge(
                    id = "baseline.lunch", title = "Take your lunch break",
                    body = "Heavier weeks are when breaks get skipped. Hold on to today's lunch break.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
                Nudge(
                    id = "baseline.breathe", title = "One slow minute",
                    body = "Take a minute of slow breathing before your next stretch of work.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
            )
        }

        is TrendPattern.LowEnergyStreak -> {
            val reason = "Your energy has been low for ${pattern.days} days in a row."
            listOf(
                Nudge(
                    id = "energy.lunch", title = "Refuel properly today",
                    body = "Give yourself an unhurried lunch away from work. Food, daylight, and a few minutes of movement all help on low-energy days.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
                Nudge(
                    id = "energy.pto", title = "Check your time-off balance",
                    body = "Several low-energy days in a row can be a sign your tank needs more than a night to refill. Consider planning a day off.",
                    reason = reason, action = NudgeAction.PLAN_TIME_OFF,
                ),
            )
        }

        is TrendPattern.NightShiftRun -> {
            val reason = "You've worked ${pattern.nights} night shifts in a row."
            listOf(
                Nudge(
                    id = "night.sleep", title = "Protect your daytime sleep",
                    body = "Make your room dark, cool and quiet, and keep your phone out of reach for the first few hours. A short wind-down on the way home helps too.",
                    reason = reason, action = NudgeAction.NONE,
                ),
                Nudge(
                    id = "night.breathe", title = "Two slow minutes before sleep",
                    body = "Slow breathing can help your body shift out of work mode after a night shift. Try it before you sleep today.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
                Nudge(
                    id = "night.switch", title = "Plan the switch back",
                    body = "After a run of nights, a short nap and an earlier bedtime the next day can help you get back to days.",
                    reason = reason, action = NudgeAction.NONE,
                ),
            )
        }

        is TrendPattern.MissedBreaks -> {
            val reason = "You missed your meal break on ${pattern.missed} of your last ${pattern.shifts} shifts."
            listOf(
                Nudge(
                    id = "breaks.claim", title = "Claim your break",
                    body = "On your next shift, ask a colleague to cover you for 15 minutes, and offer the same in return. Breaks are easier to take when the team takes them together.",
                    reason = reason, action = NudgeAction.BREAK_REMINDER,
                ),
                Nudge(
                    id = "breaks.food", title = "Pack food you can grab",
                    body = "When a full break isn't possible, food and water you can reach quickly help you get through. Pack something before your next shift.",
                    reason = reason, action = NudgeAction.NONE,
                ),
            )
        }

        is TrendPattern.LongShiftRun -> {
            val reason = "You've worked ${pattern.shifts} shifts of 12 hours or more in the last week."
            listOf(
                Nudge(
                    id = "long.between", title = "Guard the time between shifts",
                    body = "After long shifts, protect what's left of the day: a real meal, some daylight, and an early wind-down.",
                    reason = reason, action = NudgeAction.NONE,
                ),
                Nudge(
                    id = "long.dayoff", title = "A day that's truly off",
                    body = "Several long shifts in a week add up. If you can, keep your next day off free of extra shifts and errands.",
                    reason = reason, action = NudgeAction.PLAN_TIME_OFF,
                ),
                Nudge(
                    id = "long.breathe", title = "A minute to come down",
                    body = "After a long shift, a minute of slow breathing can help you switch off before you sleep.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
            )
        }

        TrendPattern.Improving -> {
            val reason = "Your check-ins have been getting lighter this week."
            listOf(
                Nudge(
                    id = "improving.keep", title = "Something is working",
                    body = "Take a second to notice what's been different this week, so you can keep it when things get busy again.",
                    reason = reason, action = NudgeAction.NONE,
                ),
                Nudge(
                    id = "improving.breathe", title = "Bank a calm minute",
                    body = "Good weeks are the easiest time to build a habit. Try a minute of slow breathing today.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
            )
        }

        TrendPattern.Steady -> {
            val reason = "Nothing in your recent check-ins stands out."
            listOf(
                Nudge(
                    id = "steady.lunch", title = "Keep your lunch break",
                    body = "Step away from work for lunch today. Routine breaks are what keep steady weeks steady.",
                    reason = reason, action = NudgeAction.LUNCH_REMINDER,
                ),
                Nudge(
                    id = "steady.breathe", title = "A minute of slow breathing",
                    body = "Take one unhurried minute before the day speeds up.",
                    reason = reason, action = NudgeAction.BREATHING,
                ),
                Nudge(
                    id = "steady.outside", title = "Get some daylight",
                    body = "If you can, spend a few minutes outside today. A short walk between tasks is plenty.",
                    reason = reason, action = NudgeAction.NONE,
                ),
                Nudge(
                    id = "steady.plan", title = "Put something restful on the calendar",
                    body = "Time off is easier to take when it's planned ahead. Is there a day in the next couple of months you could claim?",
                    reason = reason, action = NudgeAction.PLAN_TIME_OFF,
                ),
            )
        }
    }
}
