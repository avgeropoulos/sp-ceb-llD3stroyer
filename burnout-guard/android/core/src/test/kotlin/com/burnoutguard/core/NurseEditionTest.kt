package com.burnoutguard.core

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** The same examples are in the iOS NurseEditionTests. */
class NurseEditionTest {
    private val today = DayKey(2026, 12, 3)

    private fun entry(
        daysAgo: Int, shift: ShiftType? = null, length: ShiftLength? = null,
        meal: Boolean? = null, late: Boolean? = null, sleep: Int = 4,
    ) = CheckIn(
        day = today.adding(-daysAgo), sleep = sleep, energy = 4, mood = 4, hadDowntime = true,
        tookLunchBreak = meal, shift = shift, shiftLength = length, stayedLate = late,
    )

    @After
    fun reset() {
        Edition.current = Edition.GENERAL
    }

    @Test
    fun nightShiftRunNeedsTwoInARowEndingRecently() {
        val two = TrendAnalyzer.report(listOf(entry(1, ShiftType.NIGHT), entry(0, ShiftType.NIGHT)), today)
        assertEquals(TrendPattern.NightShiftRun(2), two.patterns.first())
        val broken = TrendAnalyzer.report(listOf(entry(2, ShiftType.NIGHT), entry(1, ShiftType.DAY), entry(0, ShiftType.NIGHT)), today)
        assertFalse(broken.patterns.any { it is TrendPattern.NightShiftRun })
        val old = TrendAnalyzer.report(listOf(entry(4, ShiftType.NIGHT), entry(3, ShiftType.NIGHT)), today)
        assertFalse(old.patterns.any { it is TrendPattern.NightShiftRun })
    }

    @Test
    fun missedBreaksNeedTwoAndHalfOfAnsweredShifts() {
        val missed = (0..3).map { entry(it, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = it >= 2) }
        val report = TrendAnalyzer.report(missed, today)
        assertTrue(report.patterns.contains(TrendPattern.MissedBreaks(missed = 2, shifts = 4)))
        val mostlyTaken = (0..4).map { entry(it, ShiftType.DAY, meal = it != 0) }
        assertFalse(TrendAnalyzer.report(mostlyTaken, today).patterns.any { it is TrendPattern.MissedBreaks })
        // Days off don't count, even if the meal question was answered.
        val daysOff = (0..3).map { entry(it, ShiftType.OFF, meal = false) }
        assertFalse(TrendAnalyzer.report(daysOff, today).patterns.any { it is TrendPattern.MissedBreaks })
    }

    @Test
    fun longShiftRunCountsTwelveHourShiftsThisWeek() {
        val week = listOf(entry(6, ShiftType.DAY, ShiftLength.TWELVE_PLUS), entry(4, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS),
            entry(2, ShiftType.DAY, ShiftLength.TWELVE_PLUS), entry(1, ShiftType.DAY, ShiftLength.ABOUT_10), entry(8, ShiftType.DAY, ShiftLength.TWELVE_PLUS))
        assertTrue(TrendAnalyzer.report(week, today).patterns.contains(TrendPattern.LongShiftRun(3)))
    }

    @Test
    fun priorityPutsSleepAndMoodBeforeShiftPatterns() {
        val nights = (0..2).map { entry(it, ShiftType.NIGHT, sleep = 1) }
        val patterns = TrendAnalyzer.report(nights, today).patterns
        assertEquals(TrendPattern.PoorSleepStreak(3), patterns[0])
        assertEquals(TrendPattern.NightShiftRun(3), patterns[1])
    }

    @Test
    fun generalCheckInsNeverTriggerShiftPatterns() {
        val plain = (0..13).map { entry(it) }
        val patterns = TrendAnalyzer.report(plain, today).patterns
        assertFalse(patterns.any { it is TrendPattern.NightShiftRun || it is TrendPattern.MissedBreaks || it is TrendPattern.LongShiftRun })
    }

    @Test
    fun nurseWordingReplacesLunchWithMealBreaks() {
        val general = NudgeEngine.candidates(TrendPattern.Steady, Edition.GENERAL).first()
        assertEquals("steady.lunch", general.id)
        assertEquals(NudgeAction.LUNCH_REMINDER, general.action)
        val nurse = NudgeEngine.candidates(TrendPattern.Steady, Edition.NURSE).first()
        assertEquals("Keep your meal break", nurse.title)
        assertEquals(NudgeAction.BREAK_REMINDER, nurse.action)
        val patterns = listOf(
            TrendPattern.PoorSleepStreak(3), TrendPattern.LowMoodWeek(4), TrendPattern.RisingStrain(4.0),
            TrendPattern.DecliningRecovery(1, 7), TrendPattern.StrainAboveBaseline(12.0), TrendPattern.LowEnergyStreak(3),
            TrendPattern.NightShiftRun(2), TrendPattern.MissedBreaks(2, 3), TrendPattern.LongShiftRun(3),
            TrendPattern.Improving, TrendPattern.Steady,
        )
        val all = patterns.flatMap { NudgeEngine.candidates(it, Edition.NURSE) }
        assertEquals("ids stay unique", all.size, all.map { it.id }.toSet().size)
        for (n in all) {
            val text = "${n.title} ${n.body} ${n.reason}".lowercase()
            assertFalse("${n.id} mentions lunch", "lunch" in text)
            assertFalse("${n.id} uses the 12:30 reminder", n.action == NudgeAction.LUNCH_REMINDER)
            for (word in listOf("diagnos", "disorder", "insomnia", "treat", "symptom", "—")) {
                assertFalse("${n.id} contains $word", word in text)
            }
        }
    }

    @Test
    fun nurseContentIsBuiltInAndSeparate() {
        Edition.current = Edition.NURSE
        val nurse = ContentLibrary.bundled
        assertEquals("nurse", nurse.edition)
        assertTrue(nurse.isUsable)
        assertTrue(nurse.articles.any { it.id == "night-shifts" })
        assertTrue(nurse.evidence.all { "Nursing" in it.fields || "all" in it.fields })
        assertTrue(ContentConfig.URL.contains("/content/nurse/v1/"))
        Edition.current = Edition.GENERAL
        val general = ContentLibrary.bundled
        assertEquals("general", general.edition)
        assertFalse("a general pack is not usable in the nurse app", run { Edition.current = Edition.NURSE; general.isUsable })
        Edition.current = Edition.GENERAL
        assertTrue(general.isUsable)
    }

    @Test
    fun weekReviewCountsShifts() {
        val week = listOf(entry(0, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, late = true), entry(1, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS),
            entry(2, ShiftType.OFF), entry(3, ShiftType.DAY, ShiftLength.UP_TO_8, late = true))
        val r = WeekReview.make(week, today = today)
        assertEquals(3, r.shiftsWorked)
        assertEquals(2, r.nightShifts)
        assertEquals(2, r.longShifts)
        assertEquals(2, r.stayedLateShifts)
    }

    @Test
    fun exportIncludesShiftAnswersOnlyWhenGiven() {
        val json = DataExport.toJson(listOf(entry(0, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true), entry(1)), emptyList())
        assertTrue(Regex("\"shift\" ?: ?\"night\"").containsMatchIn(json))
        assertTrue(Regex("\"shiftLength\" ?: ?\"twelvePlus\"").containsMatchIn(json))
        assertTrue(Regex("\"stayedLate\" ?: ?true").containsMatchIn(json))
        assertEquals(1, Regex("\"shift\" ?:").findAll(json).count())
    }
}
