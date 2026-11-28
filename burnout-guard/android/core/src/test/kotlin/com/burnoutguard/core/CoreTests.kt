package com.burnoutguard.core

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/**
 * The iOS app's tests (Tests/BurnoutGuardCoreTests/CoreTests.swift), ported one
 * for one: same names, same fixtures, same expected values. If a test changes
 * there, change it here too.
 */
class CoreTests {
    private val today = DayKey(year = 2026, month = 11, day = 28)

    /** A calm, well-rested day `daysAgo` days before today, with overrides. */
    private fun entry(
        daysAgo: Int,
        sleep: Int = 4,
        energy: Int = 4,
        mood: Int = 4,
        signals: Set<BodySignal> = emptySet(),
        downtime: Boolean = true,
    ): CheckIn = CheckIn(
        day = today.adding(days = -daysAgo), sleep = sleep, energy = energy, mood = mood,
        bodySignals = signals, hadDowntime = downtime,
    )

    // DayKey

    @Test
    fun testDayKeyArithmeticCrossesMonthAndLeapDay() {
        assertEquals(DayKey(year = 2024, month = 3, day = 1), DayKey(year = 2024, month = 2, day = 28).adding(days = 2))
        assertEquals(DayKey(year = 2025, month = 12, day = 31), DayKey(year = 2026, month = 1, day = 1).adding(days = -1))
        assertEquals(30, today.daysSince(today.adding(days = -30)))
        assertEquals("2026-11-28", today.toString())
        assertEquals(today, DayKey.parse("2026-11-28"))
    }

    // Strain

    @Test
    fun testStrainRange() {
        assertEquals(0.0, entry(0, sleep = 5, energy = 5, mood = 5).strain, 0.0)
        val worst = entry(
            0, sleep = 1, energy = 1, mood = 1,
            signals = setOf(BodySignal.TENSION, BodySignal.HEADACHE, BodySignal.STOMACH), downtime = false,
        )
        assertEquals(100.0, worst.strain, 0.0)
    }

    @Test
    fun testAnswersAreClampedToScale() {
        val checkIn = CheckIn(day = today, sleep = 9, energy = 0, mood = 3, hadDowntime = true)
        assertEquals(5, checkIn.sleep)
        assertEquals(1, checkIn.energy)
    }

    // Patterns

    @Test
    fun testThreeConsecutivePoorSleepNightsAreDetected() {
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(3), entry(2, sleep = 2), entry(1, sleep = 1), entry(0, sleep = 2)), today = today,
        )
        assertEquals(TrendPattern.PoorSleepStreak(nights = 3), report.patterns.first())
    }

    @Test
    fun testTwoPoorNightsAreNotAStreak() {
        val report = TrendAnalyzer.report(checkIns = listOf(entry(2), entry(1, sleep = 1), entry(0, sleep = 2)), today = today)
        assertEquals(listOf<TrendPattern>(TrendPattern.Steady), report.patterns)
    }

    @Test
    fun testMissedDayBreaksSleepStreak() {
        // Poor sleep on days 3, 2 and 0, but nothing logged yesterday.
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(3, sleep = 1), entry(2, sleep = 1), entry(0, sleep = 1)), today = today,
        )
        assertFalse(report.patterns.any { it is TrendPattern.PoorSleepStreak })
    }

    @Test
    fun testStreakStillCountsBeforeTodaysCheckIn() {
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(3, sleep = 2), entry(2, sleep = 2), entry(1, sleep = 2)), today = today,
        )
        assertEquals(TrendPattern.PoorSleepStreak(nights = 3), report.patterns.first())
    }

    @Test
    fun testOldStreakIsIgnored() {
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(6, sleep = 1), entry(5, sleep = 1), entry(4, sleep = 1)), today = today,
        )
        assertEquals(listOf<TrendPattern>(TrendPattern.Steady), report.patterns)
    }

    @Test
    fun testSteadilyRisingStrainIsDetected() {
        // Mood and energy slide a little every day; sleep stays fine.
        val week = listOf(
            entry(6, energy = 5, mood = 5), entry(5, energy = 5, mood = 4), entry(4, energy = 4, mood = 4),
            entry(3, energy = 4, mood = 3), entry(2, energy = 3, mood = 3, signals = setOf(BodySignal.TENSION)),
            entry(1, energy = 3, mood = 3, signals = setOf(BodySignal.TENSION, BodySignal.HEADACHE)),
            entry(0, energy = 3, mood = 3, signals = setOf(BodySignal.TENSION, BodySignal.HEADACHE), downtime = false),
        )
        val report = TrendAnalyzer.report(checkIns = week, today = today)
        val first = report.patterns.first()
        if (first !is TrendPattern.RisingStrain) {
            fail("Expected rising strain, got ${report.patterns}")
            return
        }
        assertTrue(first.pointsPerDay > 3)
    }

    @Test
    fun testRisingButStillLowStrainIsNotFlagged() {
        val week = listOf(
            entry(4, sleep = 5, energy = 5, mood = 5), entry(3, sleep = 5, energy = 5, mood = 5),
            entry(2, sleep = 5, energy = 5, mood = 4), entry(1, sleep = 5, energy = 4, mood = 4),
            entry(0, sleep = 4, energy = 4, mood = 4),
        )
        assertEquals(listOf<TrendPattern>(TrendPattern.Steady), TrendAnalyzer.report(checkIns = week, today = today).patterns)
    }

    @Test
    fun testDecliningRecoveryIsDetected() {
        val week = (0 until 7).map { entry(it, downtime = it == 5) }
        val report = TrendAnalyzer.report(checkIns = week, today = today)
        assertEquals(TrendPattern.DecliningRecovery(downtimeDays = 1, checkIns = 7), report.patterns.first())
    }

    @Test
    fun testRecoveryDropAgainstThirtyDayBaseline() {
        // Downtime nearly every day earlier in the month, then 3 of 7 this week.
        val baseline = (7 until 30).map { entry(it) }
        val week = (0 until 7).map { entry(it, downtime = it >= 4) }
        val report = TrendAnalyzer.report(checkIns = baseline + week, today = today)
        assertTrue(report.patterns.contains(TrendPattern.DecliningRecovery(downtimeDays = 3, checkIns = 7)))
        assertEquals(30, report.month.checkIns)
        assertEquals(3, report.week.downtimeDays)
    }

    @Test
    fun testWeekHeavierThanBaselineIsDetected() {
        val baseline = (7 until 30).map { entry(it, sleep = 5, energy = 5, mood = 5) }
        val week = (0 until 7).map { entry(it, sleep = 3, energy = 3, mood = 3) }
        val report = TrendAnalyzer.report(checkIns = baseline + week, today = today)
        assertTrue(report.patterns.any { it is TrendPattern.StrainAboveBaseline })
    }

    @Test
    fun testLowMoodWeekAndPriorityOrder() {
        val week = (0 until 7).map { entry(it, mood = if (it < 4) 2 else 4) }.toMutableList()
        week[0] = week[0].copy(sleep = 1)
        week[1] = week[1].copy(sleep = 1)
        week[2] = week[2].copy(sleep = 2)
        val report = TrendAnalyzer.report(checkIns = week, today = today)
        assertEquals(
            listOf(TrendPattern.PoorSleepStreak(nights = 3), TrendPattern.LowMoodWeek(days = 4)),
            report.patterns.take(2),
        )
    }

    @Test
    fun testImprovingWeek() {
        // Whole-number division on purpose: 5, 5, 4, 4, 3, 3, 2.
        val week = (0 until 7).map { entry(it, sleep = 5 - it / 2, energy = 5 - it / 2, mood = 5 - it / 2) }
        assertEquals(listOf<TrendPattern>(TrendPattern.Improving), TrendAnalyzer.report(checkIns = week, today = today).patterns)
    }

    @Test
    fun testEmptyHistoryIsSteady() {
        val report = TrendAnalyzer.report(checkIns = emptyList(), today = today)
        assertEquals(listOf<TrendPattern>(TrendPattern.Steady), report.patterns)
        assertNull(report.week.averageSleep)
        assertEquals(0, report.checkInStreak)
    }

    @Test
    fun testCheckInStreakAndFutureEntriesIgnored() {
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(2), entry(1), entry(0), entry(-1, sleep = 1)), today = today,
        )
        assertEquals(3, report.checkInStreak)
        assertEquals(3, report.week.checkIns)
    }

    // Nudges

    @Test
    fun testNudgeMatchesTopPatternAndAvoidsRepeats() {
        val report = TrendAnalyzer.report(
            checkIns = listOf(entry(2, sleep = 2), entry(1, sleep = 1), entry(0, sleep = 2)), today = today,
        )
        val first = NudgeEngine.nudge(report)
        assertEquals("sleep.breathe", first.id)
        assertEquals(NudgeAction.BREATHING, first.action)
        assertTrue(first.reason.contains("3 rough nights"))
        val second = NudgeEngine.nudge(report, recentNudgeIds = listOf(first.id))
        assertEquals("sleep.winddown", second.id)
        val all = NudgeEngine.candidates(TrendPattern.PoorSleepStreak(nights = 3)).map { it.id }
        assertTrue(all.contains(NudgeEngine.nudge(report, recentNudgeIds = all).id))
    }

    @Test
    fun testRecoveryNudgeSuggestsTimeOffAndLowMoodShowsSupport() {
        assertEquals(
            NudgeAction.PLAN_TIME_OFF,
            NudgeEngine.candidates(TrendPattern.DecliningRecovery(downtimeDays = 1, checkIns = 7)).firstOrNull()?.action,
        )
        assertTrue(NudgeEngine.candidates(TrendPattern.LowMoodWeek(days = 4)).all { it.showsSupport })
    }

    @Test
    fun testNudgeIDsAreUniqueAndCopyIsNonDiagnostic() {
        val patterns = listOf(
            TrendPattern.PoorSleepStreak(nights = 3), TrendPattern.LowMoodWeek(days = 4),
            TrendPattern.RisingStrain(pointsPerDay = 4.0),
            TrendPattern.DecliningRecovery(downtimeDays = 1, checkIns = 7), TrendPattern.StrainAboveBaseline(points = 12.0),
            TrendPattern.LowEnergyStreak(days = 3), TrendPattern.Improving, TrendPattern.Steady,
        )
        val nudges = patterns.flatMap { NudgeEngine.candidates(it) }
        assertEquals(nudges.size, nudges.map { it.id }.toSet().size)
        val banned = listOf("diagnos", "disorder", "depress", "anxiety", "insomnia", "treat", "symptom", "you have", "you should see")
        for (nudge in nudges) {
            val text = "${nudge.title} ${nudge.body} ${nudge.reason}".lowercase()
            for (word in banned) {
                assertFalse("${nudge.id} contains \"$word\"", text.contains(word))
            }
        }
    }

    // Store

    /**
     * On iOS this test writes a file and opens it again. On Android the file is
     * the app's database, which the app's own tests cover. Here the same steps
     * run on the in-memory [StoredData], and reading the exported JSON back
     * stands in for reopening the file.
     */
    @Test
    fun testStoreRoundTripReplaceAndDelete() {
        var data = StoredData()
        assertTrue(data.checkIns.isEmpty())

        data = data.saving(entry(1, signals = setOf(BodySignal.TENSION, BodySignal.TIRED_EYES)))
        data = data.saving(entry(0, sleep = 2))
        data = data.saving(entry(0, sleep = 5))   // editing today replaces, never duplicates
        val nudge = NudgeEngine.candidates(TrendPattern.Steady)[0]
        data = data.settingNudge(nudge, day = today)

        assertEquals(listOf(today.adding(days = -1), today), data.checkIns.map { it.day })
        assertEquals(5, data.checkIns.lastOrNull()?.sleep)
        assertEquals(setOf(BodySignal.TENSION, BodySignal.TIRED_EYES), data.checkIns.firstOrNull()?.bodySignals)
        assertEquals(nudge, data.nudgeOn(today))
        assertEquals(listOf(nudge.id), data.recentNudgeIds(before = today.adding(days = 1)))
        assertEquals(emptyList<String>(), data.recentNudgeIds(before = today))

        val exported = DataExport.toJson(data)
        assertTrue(exported.contains("\"2026-11-28\""))

        val reopened = JSONObject(exported)
        val checkIns = reopened.getJSONArray("checkIns")
        assertEquals(listOf("2026-11-27", "2026-11-28"), (0 until checkIns.length()).map { checkIns.getJSONObject(it).getString("day") })
        assertEquals(5, checkIns.getJSONObject(1).getInt("sleep"))
        assertEquals(listOf<Any>("tension", "tiredEyes"), checkIns.getJSONObject(0).getJSONArray("bodySignals").toList())
        val storedNudge = reopened.getJSONArray("nudges").getJSONObject(0)
        assertEquals("2026-11-28", storedNudge.getString("day"))
        assertEquals(nudge.id, storedNudge.getJSONObject("nudge").getString("id"))

        // Deleting everything leaves a fresh, empty value.
        data = StoredData()
        assertTrue(data.checkIns.isEmpty())
        assertNull(data.nudgeOn(today))
    }

    // Anonymous insights

    @Test
    fun testInsightIsCoarseAndNeedsEnoughData() {
        assertNull(AnonymousWeeklyInsight.build(checkIns = listOf(entry(0), entry(1), entry(2)), today = today, field = null))

        val week = (0 until 6).map { entry(it, sleep = if (it % 2 == 0) 3 else 4, downtime = it < 3) }
        val insight = AnonymousWeeklyInsight.build(checkIns = week, today = today, field = " Nursing ")
        if (insight == null) {
            fail("Expected an insight for a week with 6 check-ins")
            return
        }
        assertEquals("2026-W48", insight.week)
        assertEquals("Nursing", insight.field)
        assertEquals("6-7", insight.checkInRange)
        assertEquals(3.5, insight.averageSleep, 0.0)
        assertEquals("3-5", insight.downtimeRange)

        val json = insight.toJson()
        assertFalse("No calendar dates may appear in the shared payload", json.contains("2026-11"))
        val keys = JSONObject(json).keySet()
        assertEquals(
            setOf("schema", "week", "field", "checkInRange", "averageSleep", "averageEnergy", "averageMood", "downtimeRange"),
            keys,
        )
    }

    // Content

    @Test
    fun testArticleLibrary() {
        assertTrue(ArticleLibrary.all.size >= 8)
        assertEquals(ArticleLibrary.all.size, ArticleLibrary.all.map { it.id }.toSet().size)
        for (article in ArticleLibrary.all) {
            assertFalse(article.paragraphs.isEmpty())
            assertEquals(FounderProfile.byline, article.byline)
            val words = article.paragraphs.joinToString(separator = " ").split(" ").count { it.isNotEmpty() }
            assertTrue("${article.id} should stay short", words < 350)
        }
        assertEquals(2, FounderProfile.story.size)
    }
}
