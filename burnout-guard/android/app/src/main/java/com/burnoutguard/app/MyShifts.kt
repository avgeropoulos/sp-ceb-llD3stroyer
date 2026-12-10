package com.burnoutguard.app

import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.RosterReminder
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ScheduledShift
import com.burnoutguard.core.ScheduledShiftPlan
import com.burnoutguard.core.ShiftSchedule
import com.burnoutguard.core.ShiftSleepPlanner
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepItemId
import com.burnoutguard.core.reminderSchedule
import java.time.ZonedDateTime

/*
 * Shiftbloom's "My shifts" (docs/NURSE-SHIFTS.md part 1): the moments the app works
 * out from the roster on this phone's clock.
 */

/**
 * A plan minute of a shift [day] days after [today] (minutes from midnight of the shift's day)
 * as a local time: whole days added to the date, then the clock time set, so a 19:00 shift is
 * 19:00 on a daylight-saving day too (a time the clocks skip moves forward by the gap).
 */
fun timeOfShiftMinute(today: DayKey, day: Int, minute: Int, now: ZonedDateTime): ZonedDateTime {
    val days = Math.floorDiv(minute, ShiftSleepPlanner.DAY_MINUTES)
    val clock = Math.floorMod(minute, ShiftSleepPlanner.DAY_MINUTES)
    return ZonedDateTime.of(today.adding(day + days).date, java.time.LocalTime.of(clock / 60, clock % 60), now.zone)
}

/** The first planned shift (today on) that has not started yet, or null. */
fun nextScheduledShift(roster: ShiftRoster, commute: Int, now: ZonedDateTime): ScheduledShiftPlan? {
    val today = DayKey(now.toLocalDate())
    return roster.schedule(today, commute).shifts.firstOrNull { timeOfShiftMinute(today, it.shift.day, it.shift.start, now).isAfter(now) }
}

/** The roster entry for a planned shift. */
fun ScheduledShiftPlan.rosterShift(today: DayKey): RosterShift = RosterShift(today.adding(shift.day), shift.kind, shift.start, shift.end)

/**
 * "Remind me before each shift": the planner's caffeine and wind-down reminders for every
 * scheduled shift from yesterday to 13 days ahead, at times still ahead of [now]. Yesterday's
 * shift is included for its reminders only (a night shift's wind-down falls this morning).
 * Day offsets count from [now]'s date, so a reschedule after midnight is never a day out.
 * Each shift's slot is its day + 1 (0 to [ReminderKind.ROSTER_SLOTS] - 1).
 */
fun rosterReminders(roster: ShiftRoster, commute: Int, now: ZonedDateTime): List<RosterReminder> {
    val today = DayKey(now.toLocalDate())
    val shifts = roster.shifts.mapNotNull { s ->
        val day = s.date.daysSince(today)
        if (day !in -1 until ShiftSchedule.HORIZON_DAYS) null else ScheduledShift(day, s.kind, s.start, s.end, commute)
    }
    return ShiftSchedule.schedule(shifts).shifts.flatMap { planned ->
        listOf(ReminderKind.ROSTER_CAFFEINE to ShiftSleepItemId.CAFFEINE_CUTOFF, ReminderKind.ROSTER_WIND_DOWN to ShiftSleepItemId.WIND_DOWN)
            .mapNotNull { (kind, item) ->
                val minute = planned.plan.minute(item) ?: return@mapNotNull null
                val at = timeOfShiftMinute(today, planned.shift.day, minute, now)
                if (at.isAfter(now)) RosterReminder(kind, planned.shift.day + 1, at) else null
            }
    }
}

// ---------------------------------------------------------------------------------------------
// docs/SHIFTBLOOM-FIRST-WEEK.md B: roster-aware timing (the rules are in :core's FirstWeek)
// ---------------------------------------------------------------------------------------------

/** Minutes from midnight of [now]'s date. */
private fun minuteOfDay(now: ZonedDateTime): Int = now.hour * 60 + now.minute

/**
 * B.5: when the break nudge's reminder fires with a roster: 4 hours after the start of the shift
 * under way or the next one, or 4 hours from [now] once that mark has passed. Null with no such
 * shift (then the plain "in 4 hours" applies).
 */
fun rosterBreakReminder(roster: ShiftRoster, commute: Int, now: ZonedDateTime): ZonedDateTime? {
    val today = DayKey(now.toLocalDate())
    val result = roster.reminderSchedule(today, commute)
    val shift = com.burnoutguard.core.FirstWeek.breakShift(result, minuteOfDay(now)) ?: return null
    val mark = timeOfShiftMinute(today, 0, shift.absoluteStart, now).plus(com.burnoutguard.app.reminders.ReminderTimes.BREAK_DELAY)
    return if (mark.isAfter(now)) mark else now.plus(com.burnoutguard.app.reminders.ReminderTimes.BREAK_DELAY)
}

/** B.6: true while a roster shift is under way at [now] (Today hides "Three good things tonight?"). */
fun rosterShiftInProgress(roster: ShiftRoster, commute: Int, now: ZonedDateTime): Boolean {
    val today = DayKey(now.toLocalDate())
    return com.burnoutguard.core.FirstWeek.shiftInProgress(roster.reminderSchedule(today, commute), minuteOfDay(now)) != null
}

/**
 * B.6: the next time an evening reminder set for [hour]:[minute] fires after [now]: at that time,
 * unless a roster shift or its sleep window covers it; then 1 hour after the sleep, if that is
 * still the same evening before 23:00, otherwise not that day. With no roster, the plain next time.
 */
fun eveningReminderTime(roster: ShiftRoster, commute: Int, hour: Int, minute: Int, now: ZonedDateTime): ZonedDateTime {
    val today = DayKey(now.toLocalDate())
    val result = roster.reminderSchedule(today, commute)
    if (result.shifts.isEmpty()) return com.burnoutguard.app.reminders.ReminderTimes.nextDaily(now, hour, minute)
    val busy = com.burnoutguard.core.FirstWeek.busyStretches(result)
    val at = com.burnoutguard.core.FirstWeek.nextEveningReminderMinute(hour.coerceIn(0, 23) * 60 + minute.coerceIn(0, 59), minuteOfDay(now), busy)
    return timeOfShiftMinute(today, 0, at, now)
}

/**
 * True when "Remind me before each shift" already covers the planner's shift (the same date, kind
 * and start), so the planner's own caffeine and wind-down reminders are skipped: one each, not two.
 */
fun ShiftRoster.coversPlannerShift(planner: com.burnoutguard.core.ShiftSleepSettings, now: ZonedDateTime): Boolean {
    if (!remindBeforeEachShift) return false
    val day = planner.startDay.daysSince(DayKey(now.toLocalDate()))
    if (day !in -1 until ShiftSchedule.HORIZON_DAYS) return false
    val saved = on(planner.startDay) ?: return false
    return saved.kind == planner.kind && saved.start == planner.start
}
