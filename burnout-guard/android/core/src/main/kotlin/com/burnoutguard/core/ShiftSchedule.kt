package com.burnoutguard.core

/*
 * My shifts (docs/NURSE-SHIFTS.md part 1), Nurse Burnout Guard only. The reference is
 * schedule() in tools/shift_sleep_engine.py; ShiftSchedule.schedule must match
 * `scheduleCases` in evidence/golden/shift_sleep_cases.json exactly (the iOS app replays the
 * same file). The stored roster is keyed by calendar date; the engine works in day offsets
 * (0 = today). The alert wording is here too, so it is unit-tested.
 */

/** One shift in a schedule: [day] 0 is today. Times are minutes of the day (0 to 1439); an end at or before the start is the next day. */
data class ScheduledShift(
    val day: Int,
    val kind: ShiftSleepKind,
    val start: Int,
    val end: Int,
    val commute: Int = ShiftSleepSettings.DEFAULT_COMMUTE,
)

/** A shift with its sleep plan. Plan minutes count from midnight of the shift's own day. */
data class ScheduledShiftPlan(val shift: ScheduledShift, val plan: ShiftSleepPlan) {
    /** Minutes from midnight today. */
    val absoluteStart: Int get() = shift.day * ShiftSleepPlanner.DAY_MINUTES + shift.start
    val absoluteEnd: Int get() = absoluteStart + plan.length
}

/** 3 or more night shifts on consecutive days. [restMinutes]: from the run's last shift end to the next shift start, or null if there is no later shift. */
data class NightRun(val firstDay: Int, val nights: Int, val restMinutes: Int?)

/** 11 hours or less between one shift's end and the next one's start. */
data class QuickReturn(val fromDay: Int, val toDay: Int, val gapMinutes: Int)

/** A shift that starts before the previous one ends. */
data class ShiftOverlap(val fromDay: Int, val toDay: Int)

data class ShiftScheduleResult(
    /** Sorted by day. */
    val shifts: List<ScheduledShiftPlan>,
    val nightRuns: List<NightRun>,
    val quickReturns: List<QuickReturn>,
    val overlaps: List<ShiftOverlap>,
)

/** One alert row under the next-shift line, with the Sources entries it links to. */
data class ShiftAlert(val kind: Kind, val day: Int, val text: String, val evidenceIds: List<String>) {
    enum class Kind { NIGHT_RUN, QUICK_RETURN, OVERLAP }
}

object ShiftSchedule {
    /** quick-returns: 11 hours or less between shifts. */
    const val QUICK_RETURN = 11 * 60
    /** night-run-fatigue: 3 or more nights in a row. */
    const val NIGHT_RUN_ALERT = 3
    /** rest-after-nights: the longer break in the study, 55 hours. */
    const val REST_AFTER_RUN = 55 * 60
    /** The strip and the reminders cover today and the next 13 days. */
    const val HORIZON_DAYS = 14

    const val NIGHT_RUN_EVIDENCE = "night-run-fatigue"
    const val REST_EVIDENCE = "rest-after-nights"
    const val QUICK_RETURN_EVIDENCE = "quick-returns"

    /**
     * The schedule for shifts in any order (at most one per day). Shifts the planner rejects
     * (shorter than 4 or longer than 16 hours) are left out.
     */
    fun schedule(shifts: List<ScheduledShift>): ShiftScheduleResult {
        // sortedBy is stable, like Python's sorted().
        val planned = shifts.sortedBy { it.day }.mapNotNull { s ->
            ShiftSleepPlanner.plan(s.kind, s.start, s.end, s.commute)?.let { ScheduledShiftPlan(s, it) }
        }
        val quick = mutableListOf<QuickReturn>()
        val overlaps = mutableListOf<ShiftOverlap>()
        planned.zipWithNext { a, b ->
            val gap = b.absoluteStart - a.absoluteEnd
            if (gap < 0) {
                overlaps += ShiftOverlap(a.shift.day, b.shift.day)
            } else if (gap <= QUICK_RETURN) {
                quick += QuickReturn(a.shift.day, b.shift.day, gap)
            }
        }
        val runs = mutableListOf<NightRun>()
        var i = 0
        while (i < planned.size) {
            if (planned[i].shift.kind != ShiftSleepKind.NIGHT) {
                i++
                continue
            }
            var j = i
            while (j + 1 < planned.size && planned[j + 1].shift.kind == ShiftSleepKind.NIGHT &&
                planned[j + 1].shift.day == planned[j].shift.day + 1
            ) {
                j++
            }
            val nights = j - i + 1
            if (nights >= NIGHT_RUN_ALERT) {
                val rest = if (j + 1 < planned.size) planned[j + 1].absoluteStart - planned[j].absoluteEnd else null
                runs += NightRun(planned[i].shift.day, nights, rest)
            }
            i = j + 1
        }
        return ShiftScheduleResult(planned, runs, quick, overlaps)
    }

    // -----------------------------------------------------------------------------------------
    // Wording
    // -----------------------------------------------------------------------------------------

    /** "{h} hours" (h rounded down), "1 hour" for one. */
    fun hours(minutes: Int): String {
        val h = minutes.coerceAtLeast(0) / 60
        return if (h == 1) "1 hour" else "$h hours"
    }

    /** True when the break after a run of nights is known and under 55 hours. */
    fun shortRest(restMinutes: Int?): Boolean = restMinutes != null && restMinutes < REST_AFTER_RUN

    fun nightRunText(nights: Int, weekday: String, restMinutes: Int?): String {
        var text = "$nights nights in a row from $weekday. Fatigue tends to build by the second and third night."
        if (shortRest(restMinutes)) {
            text += " Only ${hours(restMinutes!!)} off after. A longer break after a run of nights went with less exhaustion."
        }
        return text
    }

    /** The quick-return alert; "less than an hour" under 60 minutes. */
    fun quickReturnText(gapMinutes: Int, fromWeekday: String, toWeekday: String): String {
        val span = if (gapMinutes < 60) "less than an hour" else hours(gapMinutes)
        return "Only $span between $fromWeekday and $toWeekday shifts. Short gaps between shifts are linked with shorter sleep and fatigue."
    }

    fun overlapText(weekday: String): String = "$weekday's shift starts before the one before it ends. Check the times."

    /** The alert rows: night runs, then quick returns, then overlaps, each by day. [weekday] names a day offset (0 = today). */
    fun alerts(result: ShiftScheduleResult, weekday: (Int) -> String): List<ShiftAlert> = buildList {
        for (run in result.nightRuns) {
            val ids = if (shortRest(run.restMinutes)) listOf(NIGHT_RUN_EVIDENCE, REST_EVIDENCE) else listOf(NIGHT_RUN_EVIDENCE)
            add(ShiftAlert(ShiftAlert.Kind.NIGHT_RUN, run.firstDay, nightRunText(run.nights, weekday(run.firstDay), run.restMinutes), ids))
        }
        for (q in result.quickReturns) {
            add(
                ShiftAlert(
                    ShiftAlert.Kind.QUICK_RETURN, q.toDay,
                    quickReturnText(q.gapMinutes, weekday(q.fromDay), weekday(q.toDay)), listOf(QUICK_RETURN_EVIDENCE),
                ),
            )
        }
        for (o in result.overlaps) add(ShiftAlert(ShiftAlert.Kind.OVERLAP, o.toDay, overlapText(weekday(o.toDay)), emptyList()))
    }
}

// ---------------------------------------------------------------------------------------------
// The stored roster
// ---------------------------------------------------------------------------------------------

/** One saved shift, keyed by calendar date (not day offset). */
data class RosterShift(val date: DayKey, val kind: ShiftSleepKind, val start: Int, val end: Int) {
    fun toValue(): Map<String, Any> = mapOf("date" to date.toString(), "kind" to kind.id, "start" to start, "end" to end)

    /** The check-in's answer for this kind of shift. */
    val shiftType: ShiftType
        get() = when (kind) {
            ShiftSleepKind.DAY -> ShiftType.DAY
            ShiftSleepKind.EVENING -> ShiftType.EVENING
            ShiftSleepKind.NIGHT -> ShiftType.NIGHT
        }

    companion object {
        /** [kind] at the planner's default times on [date]. */
        fun defaults(date: DayKey, kind: ShiftSleepKind): RosterShift {
            val (start, end) = ShiftSleepPlanner.defaultTimes(kind)
            return RosterShift(date, kind, start, end)
        }
    }
}

/**
 * The nurse's roster and the "Remind me before each shift" switch. Kept on the phone in its
 * own DataStore, written into the export and removed by Delete.
 */
data class ShiftRoster(
    /** One per date, oldest first. */
    val shifts: List<RosterShift> = emptyList(),
    val remindBeforeEachShift: Boolean = false,
) {
    val isEmpty: Boolean get() = shifts.isEmpty() && !remindBeforeEachShift

    fun on(date: DayKey): RosterShift? = shifts.firstOrNull { it.date == date }

    /** The roster with [shift] saved on [date], or that date cleared when [shift] is null ("Off"). */
    fun setting(date: DayKey, shift: RosterShift?): ShiftRoster =
        copy(shifts = (shifts.filter { it.date != date } + listOfNotNull(shift?.copy(date = date))).sortedBy { it.date })

    /**
     * What is kept when loading: yesterday on, so the check-in can preselect yesterday's shift,
     * or from [keepFrom] when that is earlier (Hours and pay keeps the current and the previous
     * pay period, docs/NURSE-TOOLS.md). Only today and later are shown and planned (see [upcoming]).
     */
    fun loaded(today: DayKey, keepFrom: DayKey? = null): ShiftRoster {
        val from = listOfNotNull(today.adding(-1), keepFrom).min()
        return copy(shifts = shifts.filter { it.date >= from })
    }

    /** Today and later, as shown on the strip. */
    fun upcoming(today: DayKey): List<RosterShift> = shifts.filter { it.date >= today }

    /** The check-in's preselected answer: yesterday's scheduled shift, if any ("Off" is never preselected). */
    fun checkInShift(today: DayKey): ShiftType? = on(today.adding(-1))?.shiftType

    /** Today and the next 13 days, as day offsets with the planner's [commute]. */
    fun scheduled(today: DayKey, commute: Int): List<ScheduledShift> = shifts.mapNotNull { s ->
        val day = s.date.daysSince(today)
        if (day !in 0 until ShiftSchedule.HORIZON_DAYS) null else ScheduledShift(day, s.kind, s.start, s.end, commute)
    }

    fun schedule(today: DayKey, commute: Int): ShiftScheduleResult = ShiftSchedule.schedule(scheduled(today, commute))

    /** Plain values for the JSON export and for storage (keys sorted by the writer). */
    fun toValue(): Map<String, Any> = mapOf(
        "remindBeforeEachShift" to remindBeforeEachShift,
        "shifts" to shifts.sortedBy { it.date }.map { it.toValue() },
    )

    fun encode(): String = Json.pretty(toValue())

    companion object {
        /** The 14 days of the strip, today first. */
        fun stripDays(today: DayKey): List<DayKey> = (0 until ShiftSchedule.HORIZON_DAYS).map { today.adding(it) }

        /** Reads what [encode] wrote. Unreadable shifts are skipped; unreadable text gives an empty roster. */
        @Suppress("UNCHECKED_CAST")
        fun decode(text: String?): ShiftRoster {
            if (text.isNullOrBlank()) return ShiftRoster()
            return try {
                val v = JsonReader.parse(text) as Map<String, Any?>
                val shifts = (v["shifts"] as List<Any?>? ?: emptyList()).mapNotNull { raw ->
                    val s = raw as? Map<String, Any?> ?: return@mapNotNull null
                    RosterShift(
                        date = DayKey.parse(s["date"] as? String ?: return@mapNotNull null) ?: return@mapNotNull null,
                        kind = ShiftSleepKind.fromId(s["kind"] as? String) ?: return@mapNotNull null,
                        start = ((s["start"] as? Double)?.toInt() ?: return@mapNotNull null).coerceIn(0, ShiftSleepPlanner.DAY_MINUTES - 1),
                        end = ((s["end"] as? Double)?.toInt() ?: return@mapNotNull null).coerceIn(0, ShiftSleepPlanner.DAY_MINUTES - 1),
                    )
                }
                ShiftRoster(
                    shifts = shifts.associateBy { it.date }.values.sortedBy { it.date },
                    remindBeforeEachShift = v["remindBeforeEachShift"] as? Boolean ?: false,
                )
            } catch (_: Exception) {
                ShiftRoster()
            }
        }
    }
}
