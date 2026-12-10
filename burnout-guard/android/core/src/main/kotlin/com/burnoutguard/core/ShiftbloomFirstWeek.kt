package com.burnoutguard.core

/*
 * Shiftbloom's first-week fixes (docs/SHIFTBLOOM-FIRST-WEEK.md), nurse edition only: the
 * roster-aware timing (the break reminder, the evening reminders, the check-in's shift length),
 * the reminder offered after the first check-in, the Outlook heads-up and the new wording, so
 * they are unit-tested. Times are wall-clock minutes from midnight today, as in
 * ScheduledShiftPlan (so they can be negative for yesterday or 1440 and over for later days).
 */

/** A shift with its planned sleep window, as one stretch from the earlier start to the later end (minutes from midnight today). */
data class BusyStretch(val start: Int, val end: Int) {
    fun covers(minute: Int): Boolean = minute in start until end
}

object FirstWeek {
    // A.4 The reminder after the first check-in

    /** The time offered on "Same time tomorrow?": the minute of the day rounded to the nearest 15 minutes (halfway rounds up), wrapping at midnight. */
    fun roundedReminderMinute(minuteOfDay: Int): Int {
        val m = Math.floorMod(minuteOfDay, ShiftSleepPlanner.DAY_MINUTES)
        return (m + 7) / 15 * 15 % ShiftSleepPlanner.DAY_MINUTES
    }

    // B.5 The break reminder fits the shift

    /** 4 hours into the shift. */
    const val BREAK_MINUTES = 4 * 60

    /** The shift under way at [now] (its start passed, its end not yet), if any. */
    fun shiftInProgress(result: ShiftScheduleResult, now: Int): ScheduledShiftPlan? =
        result.shifts.firstOrNull { now >= it.absoluteStart && now < it.absoluteStart + it.plan.length }

    /** The shift the break reminder aims at: the one under way at [now], else the first one that has not started yet. */
    fun breakShift(result: ShiftScheduleResult, now: Int): ScheduledShiftPlan? =
        shiftInProgress(result, now) ?: result.shifts.firstOrNull { it.absoluteStart > now }

    /**
     * When the break reminder fires (minutes from midnight today): 4 hours after the start of
     * [breakShift], or 4 hours from [now] when that shift is under way and its 4-hour mark has
     * already passed. Null with no shift (the button stays "Remind me in 4 hours").
     */
    fun breakReminderMinute(result: ShiftScheduleResult, now: Int): Int? {
        val shift = breakShift(result, now) ?: return null
        val mark = shift.absoluteStart + BREAK_MINUTES
        return if (mark > now) mark else now + BREAK_MINUTES
    }

    // B.6 Evening reminders skip work and sleep

    /** A moved reminder must still fire before 23:00 on its own evening. */
    const val LATEST_MINUTE = 23 * 60
    /** A moved reminder fires 1 hour after the sleep window ends. */
    const val AFTER_SLEEP = 60

    /**
     * Each shift with its sleep window, as one stretch. [result] should include yesterday's
     * shift (day -1), whose sleep can run into today.
     */
    fun busyStretches(result: ShiftScheduleResult): List<BusyStretch> = result.shifts.map { s ->
        val base = s.shift.day * ShiftSleepPlanner.DAY_MINUTES
        val shiftStart = s.shift.start
        val shiftEnd = s.shift.start + s.plan.length
        BusyStretch(base + minOf(shiftStart, s.plan.sleepStart), base + maxOf(shiftEnd, s.plan.sleepEnd))
    }

    /**
     * When an evening reminder set for [minuteOfDay] fires on the day [day] days after today
     * (minutes from midnight today): at that time when no shift or its sleep window covers it;
     * otherwise 1 hour after the end of that sleep window, if that is still the same evening
     * before 23:00; otherwise null (it skips that day).
     */
    fun eveningReminderMinute(minuteOfDay: Int, day: Int, busy: List<BusyStretch>): Int? {
        val dayStart = day * ShiftSleepPlanner.DAY_MINUTES
        val planned = dayStart + minuteOfDay
        var fire = planned
        // A moved time can land in the next stretch; a few rounds cover any roster.
        for (round in 0 until 4) {
            val covering = busy.firstOrNull { it.covers(fire) } ?: break
            fire = covering.end + AFTER_SLEEP
        }
        if (busy.any { it.covers(fire) }) return null
        if (fire == planned) return planned
        return if (fire < dayStart + LATEST_MINUTE) fire else null
    }

    /**
     * The next time an evening reminder at [minuteOfDay] fires strictly after [now] (minutes from
     * midnight today), looking at today and the next [days] - 1 days; past that, the plain time on
     * the first day after them (the roster stops there).
     */
    fun nextEveningReminderMinute(minuteOfDay: Int, now: Int, busy: List<BusyStretch>, days: Int = ShiftSchedule.HORIZON_DAYS): Int {
        for (day in 0 until days) {
            val at = eveningReminderMinute(minuteOfDay, day, busy) ?: continue
            if (at > now) return at
        }
        return days * ShiftSleepPlanner.DAY_MINUTES + minuteOfDay
    }

    // B.7 The check-in's shift length from the roster

    /**
     * The length band for a shift of [minutes]: 8 hours or less (under 9 hours), about 10 (under
     * 11 hours), 12 or more (11 hours and over), the nearest of the check-in's three answers.
     */
    fun lengthBand(minutes: Int): ShiftLength = when {
        minutes < 9 * 60 -> ShiftLength.UP_TO_8
        minutes < 11 * 60 -> ShiftLength.ABOUT_10
        else -> ShiftLength.TWELVE_PLUS
    }

    /** The check-in's preselected length: from yesterday's roster times, if yesterday has a shift. */
    fun checkInLength(roster: ShiftRoster, today: DayKey): ShiftLength? =
        roster.on(today.adding(-1))?.let { lengthBand(ShiftSleepPlanner.shiftLength(it.start, it.end)) }

    // E.18 The Outlook heads-up

    /** The days the heads-up looks at: today and the next 6. */
    const val HEADS_UP_DAYS = 7

    /**
     * One line at the top of Outlook when My shifts has a run of nights or a quick return in the
     * next 7 days ([result] from today on). A run of nights comes first.
     */
    fun outlookHeadsUp(result: ShiftScheduleResult): String? {
        val window = 0 until HEADS_UP_DAYS
        result.nightRuns.firstOrNull { it.firstDay in window }?.let { return headsUpLine("${it.nights} nights in a row") }
        if (result.quickReturns.any { it.toDay in window }) return headsUpLine("a short gap between shifts")
        return null
    }

    private fun headsUpLine(what: String): String = "Heads-up: your shifts include $what. This outlook is based on your check-ins only."
}

/** Yesterday to 13 days ahead, as day offsets with the planner's [commute] (yesterday's sleep can run into today). */
fun ShiftRoster.reminderSchedule(today: DayKey, commute: Int): ShiftScheduleResult = ShiftSchedule.schedule(
    shifts.mapNotNull { s ->
        val day = s.date.daysSince(today)
        if (day !in -1 until ShiftSchedule.HORIZON_DAYS) null else ScheduledShift(day, s.kind, s.start, s.end, commute)
    },
)
