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
import java.time.ZonedDateTime

/*
 * Nurse Burnout Guard's "My shifts" (docs/NURSE-SHIFTS.md part 1): the moments the app works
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
