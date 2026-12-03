package com.burnoutguard.core

import java.time.Instant

/**
 * Everyday body sensations a user can note. These are self-observations for
 * the user's own journal. They are never interpreted as symptoms of anything.
 *
 * [rawValue] is the name used in stored and exported data. It matches the iOS app.
 */
enum class BodySignal(val rawValue: String, val label: String) {
    TENSION("tension", "Tight shoulders or jaw"),
    HEADACHE("headache", "Headache"),
    STOMACH("stomach", "Unsettled stomach"),
    TIRED_EYES("tiredEyes", "Tired eyes"),
    RESTLESS("restless", "Restless or wired"),
    HEAVY("heavy", "Heavy or run down");

    companion object {
        fun fromRawValue(rawValue: String): BodySignal? = entries.firstOrNull { it.rawValue == rawValue }
    }
}

/** Yesterday's shift (Nurse Burnout Guard asks; Burnout Guard leaves it empty). */
enum class ShiftType(val rawValue: String) {
    OFF("off"), DAY("day"), EVENING("evening"), NIGHT("night");

    companion object {
        fun fromRawValue(raw: String?): ShiftType? = entries.firstOrNull { it.rawValue == raw }
    }
}

enum class ShiftLength(val rawValue: String) {
    UP_TO_8("upTo8"), ABOUT_10("about10"), TWELVE_PLUS("twelvePlus");

    companion object {
        fun fromRawValue(raw: String?): ShiftLength? = entries.firstOrNull { it.rawValue == raw }
    }
}

/**
 * One morning check-in: five quick answers.
 *
 * Sleep, energy and mood are always kept inside [SCALE]: anything lower becomes
 * 1 and anything higher becomes 5, both here and in [copy].
 */
class CheckIn(
    val day: DayKey,
    sleep: Int,
    energy: Int,
    mood: Int,
    bodySignals: Set<BodySignal> = emptySet(),
    /** Did the user get real downtime yesterday? */
    val hadDowntime: Boolean,
    val recordedAt: Instant = Instant.now(),
    /** Did the user take a real lunch break yesterday? Null when not answered. Optional. */
    val tookLunchBreak: Boolean? = null,
    /** Yesterday's shift, if the user worked one (nurse edition). Null when not asked. */
    val shift: ShiftType? = null,
    val shiftLength: ShiftLength? = null,
    /** Did the user stay past the end of the shift? Null when not answered. */
    val stayedLate: Boolean? = null,
) {
    /** True when yesterday was a working shift (not a day off, and answered). */
    val workedShift: Boolean get() = shift != null && shift != ShiftType.OFF

    /** 1 (very poor) ... 5 (great) */
    val sleep: Int = clamp(sleep)

    /** 1 (drained) ... 5 (full of energy) */
    val energy: Int = clamp(energy)

    /** 1 (low) ... 5 (good) */
    val mood: Int = clamp(mood)

    val bodySignals: Set<BodySignal> = bodySignals.toSet()

    /** Same as [day]: there is at most one check-in per day. */
    val id: DayKey get() = day

    /**
     * A 0 to 100 summary of the day's answers (higher = more strain).
     * It is simple arithmetic on the user's own answers, not a clinical score.
     */
    val strain: Double
        get() {
            val sleepPart = (5 - sleep).toDouble() / 4
            val energyPart = (5 - energy).toDouble() / 4
            val moodPart = (5 - mood).toDouble() / 4
            val bodyPart = minOf(bodySignals.size, 3).toDouble() / 3
            val downtimePart = if (hadDowntime) 0.0 else 1.0
            // Keep this sum in this order. The iOS app adds the parts in the same
            // order, which keeps the two apps identical down to the last decimal.
            val total = 0.25 * sleepPart + 0.20 * energyPart + 0.25 * moodPart + 0.15 * bodyPart + 0.15 * downtimePart
            return roundHalfAwayFromZero(total * 100)
        }

    val isPoorSleep: Boolean get() = sleep <= 2
    val isLowEnergy: Boolean get() = energy <= 2
    val isLowMood: Boolean get() = mood <= 2

    fun copy(
        day: DayKey = this.day,
        sleep: Int = this.sleep,
        energy: Int = this.energy,
        mood: Int = this.mood,
        bodySignals: Set<BodySignal> = this.bodySignals,
        hadDowntime: Boolean = this.hadDowntime,
        recordedAt: Instant = this.recordedAt,
        tookLunchBreak: Boolean? = this.tookLunchBreak,
        shift: ShiftType? = this.shift,
        shiftLength: ShiftLength? = this.shiftLength,
        stayedLate: Boolean? = this.stayedLate,
    ): CheckIn = CheckIn(day, sleep, energy, mood, bodySignals, hadDowntime, recordedAt, tookLunchBreak, shift, shiftLength, stayedLate)

    override fun equals(other: Any?): Boolean =
        other is CheckIn &&
            day == other.day &&
            sleep == other.sleep &&
            energy == other.energy &&
            mood == other.mood &&
            bodySignals == other.bodySignals &&
            hadDowntime == other.hadDowntime &&
            recordedAt == other.recordedAt &&
            tookLunchBreak == other.tookLunchBreak &&
            shift == other.shift &&
            shiftLength == other.shiftLength &&
            stayedLate == other.stayedLate

    override fun hashCode(): Int {
        var result = day.hashCode()
        result = 31 * result + sleep
        result = 31 * result + energy
        result = 31 * result + mood
        result = 31 * result + bodySignals.hashCode()
        result = 31 * result + hadDowntime.hashCode()
        result = 31 * result + recordedAt.hashCode()
        result = 31 * result + tookLunchBreak.hashCode()
        result = 31 * result + shift.hashCode()
        result = 31 * result + shiftLength.hashCode()
        result = 31 * result + stayedLate.hashCode()
        return result
    }

    override fun toString(): String =
        "CheckIn(day=$day, sleep=$sleep, energy=$energy, mood=$mood, bodySignals=$bodySignals, " +
            "hadDowntime=$hadDowntime, recordedAt=$recordedAt, tookLunchBreak=$tookLunchBreak, shift=$shift, " +
            "shiftLength=$shiftLength, stayedLate=$stayedLate)"

    companion object {
        /** The range of every 1 to 5 answer. */
        val SCALE: IntRange = 1..5

        private fun clamp(value: Int): Int = value.coerceIn(SCALE.first, SCALE.last)
    }
}
