package com.burnoutguard.core

/** Something the rolling 7- and 30-day windows show. Purely descriptive. */
sealed interface TrendPattern {
    data class PoorSleepStreak(val nights: Int) : TrendPattern
    data class LowMoodWeek(val days: Int) : TrendPattern
    data class RisingStrain(val pointsPerDay: Double) : TrendPattern
    data class DecliningRecovery(val downtimeDays: Int, val checkIns: Int) : TrendPattern
    data class StrainAboveBaseline(val points: Double) : TrendPattern
    data class LowEnergyStreak(val days: Int) : TrendPattern

    /** Nurse edition: night shifts on consecutive days, ending yesterday or the day before. */
    data class NightShiftRun(val nights: Int) : TrendPattern

    /** Nurse edition: meal breaks missed on most recent shifts. */
    data class MissedBreaks(val missed: Int, val shifts: Int) : TrendPattern

    /** Nurse edition: shifts of 12 hours or more in the last 7 days. */
    data class LongShiftRun(val shifts: Int) : TrendPattern
    data object Improving : TrendPattern
    data object Steady : TrendPattern
}

data class WindowSummary(
    val days: Int,
    val checkIns: Int,
    val averageSleep: Double?,
    val averageEnergy: Double?,
    val averageMood: Double?,
    val averageStrain: Double?,
    val downtimeDays: Int,
) {
    companion object {
        internal fun of(days: Int, entries: List<CheckIn>): WindowSummary = WindowSummary(
            days = days,
            checkIns = entries.size,
            averageSleep = TrendAnalyzer.mean(entries.map { it.sleep.toDouble() }),
            averageEnergy = TrendAnalyzer.mean(entries.map { it.energy.toDouble() }),
            averageMood = TrendAnalyzer.mean(entries.map { it.mood.toDouble() }),
            averageStrain = TrendAnalyzer.mean(entries.map { it.strain }),
            downtimeDays = entries.count { it.hadDowntime },
        )
    }
}

data class TrendReport(
    val today: DayKey,
    /** Today and the 6 days before it. */
    val week: WindowSummary,
    /** Today and the 29 days before it. */
    val month: WindowSummary,
    /** Most important first. Never empty: falls back to [TrendPattern.Steady]. */
    val patterns: List<TrendPattern>,
    /** Days in a row (ending today or yesterday) with a check-in. */
    val checkInStreak: Int,
)

object TrendAnalyzer {
    // Thresholds, kept together so they are easy to review and tune.
    // They must stay equal to the ones in the iOS app's TrendAnalyzer.swift.
    internal const val STREAK_LENGTH = 3
    internal const val MINIMUM_WEEK_ENTRIES = 5
    internal const val MINIMUM_BASELINE_ENTRIES = 7
    internal const val RISING_SLOPE = 3.0          // strain points per day across the week
    internal const val RISING_FLOOR = 40.0         // don't call a rise "rising stress" while strain is still low
    internal const val BASELINE_GAP = 10.0         // week average vs. the prior 23 days
    internal const val LOW_DOWNTIME_DAYS = 2
    internal const val DOWNTIME_RATE_DROP = 0.3
    internal const val LOW_MOOD_DAYS = 4
    internal const val NIGHT_RUN = 2               // night shifts in a row
    internal const val MISSED_BREAKS = 2           // at least this many, and at least half of answered shifts
    internal const val LONG_SHIFTS = 3             // 12+ hour shifts in 7 days

    fun report(checkIns: List<CheckIn>, today: DayKey): TrendReport {
        val sorted = checkIns.filter { it.day <= today }.sortedBy { it.day }
        val week = sorted.filter { today.daysSince(it.day) < 7 }
        val month = sorted.filter { today.daysSince(it.day) < 30 }
        val baseline = month.filter { today.daysSince(it.day) >= 7 }

        val patterns = mutableListOf<TrendPattern>()

        val sleepStreak = trailingStreak(sorted, today) { it.isPoorSleep }
        if (sleepStreak >= STREAK_LENGTH) {
            patterns += TrendPattern.PoorSleepStreak(nights = sleepStreak)
        }

        val lowMood = week.count { it.isLowMood }
        if (lowMood >= LOW_MOOD_DAYS) {
            patterns += TrendPattern.LowMoodWeek(days = lowMood)
        }

        val nightRun = trailingStreak(sorted, today) { it.shift == ShiftType.NIGHT }
        if (nightRun >= NIGHT_RUN) {
            patterns += TrendPattern.NightShiftRun(nights = nightRun)
        }

        val answeredShifts = week.filter { it.workedShift && it.tookLunchBreak != null }
        val missed = answeredShifts.count { it.tookLunchBreak == false }
        if (missed >= MISSED_BREAKS && missed * 2 >= answeredShifts.size) {
            patterns += TrendPattern.MissedBreaks(missed = missed, shifts = answeredShifts.size)
        }

        val longShifts = week.count { it.workedShift && it.shiftLength == ShiftLength.TWELVE_PLUS }
        if (longShifts >= LONG_SHIFTS) {
            patterns += TrendPattern.LongShiftRun(shifts = longShifts)
        }

        val weekSlope = if (week.size >= MINIMUM_WEEK_ENTRIES) slope(week, today) else null
        if (weekSlope != null && weekSlope >= RISING_SLOPE && (week.lastOrNull()?.strain ?: 0.0) >= RISING_FLOOR) {
            patterns += TrendPattern.RisingStrain(pointsPerDay = weekSlope)
        }

        if (week.size >= MINIMUM_WEEK_ENTRIES) {
            val downtime = week.count { it.hadDowntime }
            val weekRate = downtime.toDouble() / week.size.toDouble()
            val baselineRate = if (baseline.size >= MINIMUM_BASELINE_ENTRIES) {
                baseline.count { it.hadDowntime }.toDouble() / baseline.size.toDouble()
            } else {
                null
            }
            val droppedFromBaseline = baselineRate != null && weekRate <= baselineRate - DOWNTIME_RATE_DROP
            if (downtime <= LOW_DOWNTIME_DAYS || droppedFromBaseline) {
                patterns += TrendPattern.DecliningRecovery(downtimeDays = downtime, checkIns = week.size)
            }
        }

        if (week.size >= 4 && baseline.size >= MINIMUM_BASELINE_ENTRIES) {
            val weekAverage = mean(week.map { it.strain })
            val baseAverage = mean(baseline.map { it.strain })
            if (weekAverage != null && baseAverage != null && weekAverage - baseAverage >= BASELINE_GAP) {
                patterns += TrendPattern.StrainAboveBaseline(points = weekAverage - baseAverage)
            }
        }

        val energyStreak = trailingStreak(sorted, today) { it.isLowEnergy }
        if (energyStreak >= STREAK_LENGTH) {
            patterns += TrendPattern.LowEnergyStreak(days = energyStreak)
        }

        if (patterns.isEmpty()) {
            if (weekSlope != null && weekSlope <= -RISING_SLOPE) {
                patterns += TrendPattern.Improving
            } else {
                patterns += TrendPattern.Steady
            }
        }

        return TrendReport(
            today = today,
            week = WindowSummary.of(days = 7, entries = week),
            month = WindowSummary.of(days = 30, entries = month),
            patterns = patterns.toList(),
            checkInStreak = trailingStreak(sorted, today) { true },
        )
    }

    /**
     * Length of the run of consecutive calendar days, ending today or
     * yesterday, where every check-in satisfies [condition]. A missed day
     * ends the run. [sorted] must be oldest first.
     */
    internal fun trailingStreak(sorted: List<CheckIn>, today: DayKey, condition: (CheckIn) -> Boolean): Int {
        val last = sorted.lastOrNull() ?: return 0
        if (today.daysSince(last.day) > 1) return 0
        var count = 0
        var expected = last.day
        for (entry in sorted.asReversed()) {
            if (entry.day != expected || !condition(entry)) break
            count += 1
            expected = expected.adding(days = -1)
        }
        return count
    }

    /** Least-squares slope of strain against day number (points per day). */
    internal fun slope(entries: List<CheckIn>, today: DayKey): Double? {
        if (entries.size < 2) return null
        val xs = entries.map { (-today.daysSince(it.day)).toDouble() }
        val ys = entries.map { it.strain }
        val meanX = mean(xs) ?: return null
        val meanY = mean(ys) ?: return null
        var numerator = 0.0
        var denominator = 0.0
        for (index in xs.indices) {
            val x = xs[index]
            val y = ys[index]
            numerator += (x - meanX) * (y - meanY)
            denominator += (x - meanX) * (x - meanX)
        }
        return if (denominator == 0.0) null else numerator / denominator
    }

    internal fun mean(values: List<Double>): Double? {
        if (values.isEmpty()) return null
        var sum = 0.0
        for (value in values) sum += value
        return sum / values.size.toDouble()
    }
}
