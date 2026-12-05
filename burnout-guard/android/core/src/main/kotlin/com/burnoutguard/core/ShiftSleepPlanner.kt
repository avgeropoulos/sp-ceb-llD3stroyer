package com.burnoutguard.core

/*
 * The shift sleep planner (docs/NURSE-HOOK.md, part 3), Nurse Burnout Guard only. The
 * reference is plan() in tools/shift_sleep_engine.py; the golden cases are
 * evidence/golden/shift_sleep_cases.json (whole minutes, same order, invalid cases
 * rejected). All times are whole minutes from midnight at the start of the day the shift
 * starts, so they can be negative (the evening before) or 1440 and over (the next day).
 */

/** The kinds of shift the planner knows. */
enum class ShiftSleepKind(val id: String) {
    DAY("day"), EVENING("evening"), NIGHT("night");

    companion object {
        fun fromId(id: String?): ShiftSleepKind? = entries.firstOrNull { it.id == id }

        /** The planner's kind for a check-in's shift, or null for a day off. */
        fun from(shift: ShiftType?): ShiftSleepKind? = when (shift) {
            ShiftType.DAY -> DAY
            ShiftType.EVENING -> EVENING
            ShiftType.NIGHT -> NIGHT
            ShiftType.OFF, null -> null
        }
    }
}

/** One row of the plan. Declared in the reference's tie order (same minute: earlier entry first). */
enum class ShiftSleepItemId(val id: String) {
    SHIFT_START("shiftStart"),
    NAP("nap"),
    SHIFT_END("shiftEnd"),
    SUNGLASSES("sunglasses"),
    DRIVE_CHECK("driveCheck"),
    CAFFEINE_CUTOFF("caffeineCutoff"),
    WIND_DOWN("windDown"),
    SLEEP("sleep"),
    WAKE("wake");

    /** The evidence entry behind the row (content-nurse.json), or null. */
    val evidenceId: String?
        get() = when (this) {
            NAP -> "night-shift-naps"
            SUNGLASSES -> "morning-light-nurses"
            DRIVE_CHECK -> "night-shift-driving"
            CAFFEINE_CUTOFF -> "caffeine-six-hours"
            SLEEP -> "seven-hours-sleep"
            SHIFT_START, SHIFT_END, WIND_DOWN, WAKE -> null
        }

    companion object {
        fun fromId(id: String?): ShiftSleepItemId? = entries.firstOrNull { it.id == id }
    }
}

data class ShiftSleepItem(val id: ShiftSleepItemId, val minute: Int)

/** The plan for one shift: its length, the main sleep and the rows in time order. */
data class ShiftSleepPlan(
    val length: Int,
    val sleepStart: Int,
    val sleepEnd: Int,
    val items: List<ShiftSleepItem>,
) {
    /** The minute of [id], or null when the plan has no such row. */
    fun minute(id: ShiftSleepItemId): Int? = items.firstOrNull { it.id == id }?.minute
}

object ShiftSleepPlanner {
    /** seven-hours-sleep (Watson 2015). */
    const val SLEEP_MINUTES = 7 * 60
    /** caffeine-six-hours (Drake 2013). */
    const val CAFFEINE_GAP = 6 * 60
    /** Wind-down before sleep, and settling in after getting home. */
    const val WIND_DOWN = 30
    /** From waking to leaving for a day shift. */
    const val GET_READY = 60
    /** 12 hours or more counts as long (night-shift-driving, James 2023). */
    const val LONG_SHIFT = 12 * 60
    const val MIN_LENGTH = 4 * 60
    const val MAX_LENGTH = 16 * 60
    const val MAX_COMMUTE = 180
    const val DAY_MINUTES = 1440

    /** Minutes from [start] to [end] on a 24-hour clock; an end at or before the start is the next day. */
    fun shiftLength(start: Int, end: Int): Int {
        val length = Math.floorMod(end - start, DAY_MINUTES)
        return if (length == 0) DAY_MINUTES else length
    }

    /** True when a shift from [start] to [end] is 4 to 16 hours long. */
    fun isValidLength(start: Int, end: Int): Boolean = shiftLength(start, end) in MIN_LENGTH..MAX_LENGTH

    /**
     * The plan for one shift ([start] and [end] are minutes of the day, 0 to 1439), or
     * null for a time out of range or a shift shorter than 4 or longer than 16 hours.
     */
    fun plan(kind: ShiftSleepKind, start: Int, end: Int, commute: Int): ShiftSleepPlan? {
        if (start !in 0 until DAY_MINUTES || end !in 0 until DAY_MINUTES) return null
        val length = shiftLength(start, end)
        if (length !in MIN_LENGTH..MAX_LENGTH) return null
        val travel = commute.coerceIn(0, MAX_COMMUTE)
        val shiftStart = start
        val shiftEnd = start + length

        val sleep: Int
        val wake: Int
        if (kind == ShiftSleepKind.DAY) {
            // Sleep the night before, waking in time to get ready and travel in.
            wake = shiftStart - travel - GET_READY
            sleep = wake - SLEEP_MINUTES
        } else {
            // Sleep after the shift, once home and settled.
            sleep = shiftEnd + travel + WIND_DOWN
            wake = sleep + SLEEP_MINUTES
        }

        val items = mutableListOf(
            ShiftSleepItem(ShiftSleepItemId.CAFFEINE_CUTOFF, sleep - CAFFEINE_GAP),
            ShiftSleepItem(ShiftSleepItemId.WIND_DOWN, sleep - WIND_DOWN),
            ShiftSleepItem(ShiftSleepItemId.SLEEP, sleep),
            ShiftSleepItem(ShiftSleepItemId.WAKE, wake),
            ShiftSleepItem(ShiftSleepItemId.SHIFT_START, shiftStart),
            ShiftSleepItem(ShiftSleepItemId.SHIFT_END, shiftEnd),
        )
        if (kind == ShiftSleepKind.NIGHT) {
            items += ShiftSleepItem(ShiftSleepItemId.NAP, shiftStart + length / 2)
            items += ShiftSleepItem(ShiftSleepItemId.SUNGLASSES, shiftEnd)
        }
        if (kind == ShiftSleepKind.NIGHT || length >= LONG_SHIFT) {
            items += ShiftSleepItem(ShiftSleepItemId.DRIVE_CHECK, shiftEnd)
        }
        return ShiftSleepPlan(
            length = length,
            sleepStart = sleep,
            sleepEnd = wake,
            items = items.sortedWith(compareBy<ShiftSleepItem> { it.minute }.thenBy { it.id.ordinal }),
        )
    }

    /** The default start and end (minutes of the day) for [kind]: day 07:00 to 19:00, evening 15:00 to 23:00, night 19:00 to 07:00. */
    fun defaultTimes(kind: ShiftSleepKind): Pair<Int, Int> = when (kind) {
        ShiftSleepKind.DAY -> 7 * 60 to 19 * 60
        ShiftSleepKind.EVENING -> 15 * 60 to 23 * 60
        ShiftSleepKind.NIGHT -> 19 * 60 to 7 * 60
    }
}

/**
 * What the nurse last entered on "Plan sleep around a shift", and the two reminder
 * switches. Kept on the phone, written into the export and removed by Delete.
 */
data class ShiftSleepSettings(
    val kind: ShiftSleepKind,
    /** The day the shift starts. */
    val startDay: DayKey,
    /** Minutes of the day, 0 to 1439. */
    val start: Int,
    val end: Int,
    /** 0 to [COMMUTE_MAX] in steps of [COMMUTE_STEP]. */
    val commute: Int = DEFAULT_COMMUTE,
    val caffeineReminder: Boolean = false,
    val windDownReminder: Boolean = false,
) {
    val plan: ShiftSleepPlan? get() = ShiftSleepPlanner.plan(kind, start, end, commute)

    /** Plain values for the JSON export and for storage (keys sorted by the writer). */
    fun toValue(): Map<String, Any> = mapOf(
        "kind" to kind.id,
        "startDay" to startDay.toString(),
        "start" to start,
        "end" to end,
        "commute" to commute,
        "caffeineReminder" to caffeineReminder,
        "windDownReminder" to windDownReminder,
    )

    fun encode(): String = Json.pretty(toValue())

    companion object {
        const val DEFAULT_COMMUTE = 30
        const val COMMUTE_STEP = 5
        const val COMMUTE_MAX = 120

        /** Reads what [encode] wrote. Anything unreadable gives null (never a crash). */
        @Suppress("UNCHECKED_CAST")
        fun decode(text: String?): ShiftSleepSettings? {
            if (text.isNullOrBlank()) return null
            return try {
                val v = JsonReader.parse(text) as Map<String, Any?>
                ShiftSleepSettings(
                    kind = ShiftSleepKind.fromId(v["kind"] as String?) ?: return null,
                    startDay = DayKey.parse(v["startDay"] as String? ?: return null) ?: return null,
                    start = (v["start"] as Double).toInt().coerceIn(0, ShiftSleepPlanner.DAY_MINUTES - 1),
                    end = (v["end"] as Double).toInt().coerceIn(0, ShiftSleepPlanner.DAY_MINUTES - 1),
                    commute = ((v["commute"] as Double?)?.toInt() ?: DEFAULT_COMMUTE).coerceIn(0, COMMUTE_MAX),
                    caffeineReminder = v["caffeineReminder"] as Boolean? ?: false,
                    windDownReminder = v["windDownReminder"] as Boolean? ?: false,
                )
            } catch (_: Exception) {
                null
            }
        }
    }
}
