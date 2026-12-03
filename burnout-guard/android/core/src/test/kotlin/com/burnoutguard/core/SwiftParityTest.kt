package com.burnoutguard.core

import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Guards for the places where Kotlin and Swift quietly disagree, so the
 * Android and iOS apps keep giving the same answers for the same check-ins.
 */
class SwiftParityTest {
    private val today = DayKey(year = 2026, month = 11, day = 28)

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

    private fun signals(count: Int): Set<BodySignal> = BodySignal.entries.take(count).toSet()

    // Rounding

    @Test
    fun halvesRoundAwayFromZeroLikeSwift() {
        assertEquals(1.0, roundHalfAwayFromZero(0.5), 0.0)
        assertEquals(2.0, roundHalfAwayFromZero(1.5), 0.0)
        assertEquals(3.0, roundHalfAwayFromZero(2.5), 0.0)   // Kotlin's round() gives 2
        assertEquals(5.0, roundHalfAwayFromZero(4.5), 0.0)   // Kotlin's round() gives 4
        assertEquals(-1.0, roundHalfAwayFromZero(-0.5), 0.0)
        assertEquals(-3.0, roundHalfAwayFromZero(-2.5), 0.0)
        assertEquals(2.0, roundHalfAwayFromZero(2.4), 0.0)
        assertEquals(3.0, roundHalfAwayFromZero(2.6), 0.0)
        assertEquals(-2.0, roundHalfAwayFromZero(-2.4), 0.0)
        assertEquals(0.0, roundHalfAwayFromZero(0.0), 0.0)
        // The largest number below one half must not be pushed up to 1.
        assertEquals(0.0, roundHalfAwayFromZero(0.49999999999999994), 0.0)
        assertEquals(1e300, roundHalfAwayFromZero(1e300), 0.0)
        assertTrue(roundHalfAwayFromZero(Double.NaN).isNaN())
    }

    @Test
    fun strainOnAnExactHalfRoundsUp() {
        // Each of these adds up to exactly something-and-a-half before rounding.
        // Swift rounds them up. Kotlin's round() would give one point less.
        assertEquals(73.0, entry(0, sleep = 1, energy = 1, mood = 3, downtime = false).strain, 0.0)
        assertEquals(63.0, entry(0, sleep = 1, energy = 1, mood = 3, signals = signals(1)).strain, 0.0)
        assertEquals(53.0, entry(0, sleep = 1, energy = 2, mood = 3).strain, 0.0)
        assertEquals(43.0, entry(0, sleep = 1, energy = 4, mood = 3).strain, 0.0)
        assertEquals(83.0, entry(0, sleep = 1, energy = 2, mood = 3, signals = signals(3), downtime = false).strain, 0.0)
    }

    @Test
    fun strainJustBesideAHalfRoundsToTheNearerSide() {
        // 57.49999999999999 and 57.50000000000001 before rounding.
        assertEquals(57.0, entry(0, sleep = 1, energy = 1, mood = 3).strain, 0.0)
        assertEquals(58.0, entry(0, sleep = 1, energy = 2, mood = 3, signals = signals(1)).strain, 0.0)
    }

    @Test
    fun everyPossibleStrainScoreAddsUpToTheReferenceTotal() {
        // All 1000 combinations of answers. The total was worked out separately
        // from the Swift formula with halves rounded away from zero.
        var total = 0.0
        var count = 0
        for (sleep in 1..5) for (energy in 1..5) for (mood in 1..5) for (body in 0..3) for (downtime in listOf(true, false)) {
            val strain = entry(0, sleep = sleep, energy = energy, mood = mood, signals = signals(body), downtime = downtime).strain
            assertTrue(strain in 0.0..100.0)
            assertEquals(strain, Math.floor(strain), 0.0)
            total += strain
            count += 1
        }
        assertEquals(1000, count)
        assertEquals(50081.0, total, 0.0)
    }

    @Test
    fun onlyTheFirstThreeBodySignalsAddStrain() {
        val three = entry(0, signals = signals(3)).strain
        assertEquals(three, entry(0, signals = signals(6)).strain, 0.0)
        assertTrue(three > entry(0, signals = signals(2)).strain)
    }

    @Test
    fun insightAveragesRoundToTheNearestHalfWithTiesGoingUp() {
        fun averageSleep(vararg sleep: Int): Double? =
            AnonymousWeeklyInsight.build(sleep.mapIndexed { index, value -> entry(index, sleep = value) }, today, null)?.averageSleep

        assertEquals(3.5, averageSleep(3, 3, 3, 4)!!, 0.0)   // mean 3.25; Kotlin's round() would give 3.0
        assertEquals(2.5, averageSleep(2, 2, 2, 3)!!, 0.0)   // mean 2.25; Kotlin's round() would give 2.0
        assertEquals(4.0, averageSleep(3, 4, 4, 4)!!, 0.0)   // mean 3.75
        assertEquals(3.0, averageSleep(3, 3, 3, 3, 4)!!, 0.0) // mean 3.2
    }

    // Day windows

    @Test
    fun weekIsTodayAndTheSixDaysBefore() {
        val report = TrendAnalyzer.report(listOf(entry(7), entry(6), entry(0)), today)
        assertEquals(2, report.week.checkIns)
        assertEquals(7, report.week.days)
        assertEquals(3, report.month.checkIns)
    }

    @Test
    fun monthIsTodayAndTheTwentyNineDaysBefore() {
        val report = TrendAnalyzer.report(listOf(entry(30), entry(29), entry(0)), today)
        assertEquals(2, report.month.checkIns)
        assertEquals(30, report.month.days)
    }

    @Test
    fun insightWeekLeavesOutTomorrowAndSevenDaysAgo() {
        val fourInside = listOf(entry(6), entry(5), entry(1), entry(0))
        assertEquals("4-5", AnonymousWeeklyInsight.build(fourInside, today, null)?.checkInRange)
        val threeInside = listOf(entry(7), entry(6), entry(1), entry(0), entry(-1))
        assertNull(AnonymousWeeklyInsight.build(threeInside, today, null))
    }

    @Test
    fun streakMustEndTodayOrYesterday() {
        assertEquals(3, TrendAnalyzer.report(listOf(entry(2), entry(1), entry(0)), today).checkInStreak)
        assertEquals(3, TrendAnalyzer.report(listOf(entry(3), entry(2), entry(1)), today).checkInStreak)
        assertEquals(0, TrendAnalyzer.report(listOf(entry(4), entry(3), entry(2)), today).checkInStreak)
        // A gap ends the run: only yesterday and today count here.
        assertEquals(2, TrendAnalyzer.report(listOf(entry(4), entry(3), entry(1), entry(0)), today).checkInStreak)
    }

    @Test
    fun checkInsCanArriveInAnyOrder() {
        val inOrder = listOf(entry(3), entry(2, sleep = 2), entry(1, sleep = 1), entry(0, sleep = 2))
        assertEquals(TrendAnalyzer.report(inOrder, today), TrendAnalyzer.report(inOrder.reversed(), today))
    }

    // Pattern priority

    @Test
    fun patternsComeOutInTheSameOrderAsOnIos() {
        // A month of easy days, then a week where everything is hard.
        val baseline = (7 until 30).map { entry(it, sleep = 5, energy = 5, mood = 5) }
        val week = (0 until 7).map { entry(it, sleep = 1, energy = 1, mood = 1, downtime = false) }
        val patterns = TrendAnalyzer.report(baseline + week, today).patterns
        assertEquals(
            listOf(
                TrendPattern.PoorSleepStreak(nights = 7),
                TrendPattern.LowMoodWeek(days = 7),
                TrendPattern.DecliningRecovery(downtimeDays = 0, checkIns = 7),
                TrendPattern.StrainAboveBaseline(points = 85.0),
                TrendPattern.LowEnergyStreak(days = 7),
            ),
            patterns,
        )
    }

    @Test
    fun thresholdsMatchTheIosApp() {
        assertEquals(3, TrendAnalyzer.STREAK_LENGTH)
        assertEquals(5, TrendAnalyzer.MINIMUM_WEEK_ENTRIES)
        assertEquals(7, TrendAnalyzer.MINIMUM_BASELINE_ENTRIES)
        assertEquals(3.0, TrendAnalyzer.RISING_SLOPE, 0.0)
        assertEquals(40.0, TrendAnalyzer.RISING_FLOOR, 0.0)
        assertEquals(10.0, TrendAnalyzer.BASELINE_GAP, 0.0)
        assertEquals(2, TrendAnalyzer.LOW_DOWNTIME_DAYS)
        assertEquals(0.3, TrendAnalyzer.DOWNTIME_RATE_DROP, 0.0)
        assertEquals(4, TrendAnalyzer.LOW_MOOD_DAYS)
    }

    @Test
    fun slopeIsLeastSquaresPointsPerDay() {
        // Strain 0, 35, 70 on three days in a row climbs 35 points a day.
        val entries = listOf(
            entry(2, sleep = 5, energy = 5, mood = 5),
            entry(1, sleep = 3, energy = 3, mood = 3),
            entry(0, sleep = 1, energy = 1, mood = 1),
        )
        assertEquals(listOf(0.0, 35.0, 70.0), entries.map { it.strain })
        assertEquals(35.0, TrendAnalyzer.slope(entries, today)!!, 1e-9)
        assertNull(TrendAnalyzer.slope(entries.take(1), today))
    }

    // Nudges

    @Test
    fun whenEveryNudgeWasShownRecentlyTheDayPicksOne() {
        // 2026-11-28 is 1062 days after 2024-01-01. 1062 leaves 0 when divided
        // by 3 and 2 when divided by 4.
        assertEquals(1062, today.daysSince(DayKey(year = 2024, month = 1, day = 1)))

        val sleepReport = TrendAnalyzer.report(listOf(entry(2, sleep = 2), entry(1, sleep = 1), entry(0, sleep = 2)), today)
        val sleepIds = NudgeEngine.candidates(TrendPattern.PoorSleepStreak(nights = 3)).map { it.id }
        assertEquals("sleep.breathe", NudgeEngine.nudge(sleepReport, recentNudgeIds = sleepIds).id)

        val steadyReport = TrendAnalyzer.report(emptyList(), today)
        val steadyIds = NudgeEngine.candidates(TrendPattern.Steady).map { it.id }
        assertEquals("steady.outside", NudgeEngine.nudge(steadyReport, recentNudgeIds = steadyIds).id)
        // The next day moves on to the next one.
        val tomorrow = TrendAnalyzer.report(emptyList(), today.adding(days = 1))
        assertEquals("steady.plan", NudgeEngine.nudge(tomorrow, recentNudgeIds = steadyIds).id)
    }

    @Test
    fun nudgeIdsAndOrderMatchTheIosApp() {
        fun ids(pattern: TrendPattern) = NudgeEngine.candidates(pattern).map { it.id }
        assertEquals(listOf("sleep.breathe", "sleep.winddown", "sleep.lunch"), ids(TrendPattern.PoorSleepStreak(nights = 3)))
        assertEquals(listOf("mood.connect", "mood.breathe"), ids(TrendPattern.LowMoodWeek(days = 4)))
        assertEquals(listOf("strain.breathe", "strain.lunch", "strain.pto"), ids(TrendPattern.RisingStrain(pointsPerDay = 4.0)))
        assertEquals(
            listOf("recovery.pto", "recovery.lunch", "recovery.evening"),
            ids(TrendPattern.DecliningRecovery(downtimeDays = 1, checkIns = 7)),
        )
        assertEquals(listOf("baseline.lunch", "baseline.breathe"), ids(TrendPattern.StrainAboveBaseline(points = 12.0)))
        assertEquals(listOf("energy.lunch", "energy.pto"), ids(TrendPattern.LowEnergyStreak(days = 3)))
        assertEquals(listOf("improving.keep", "improving.breathe"), ids(TrendPattern.Improving))
        assertEquals(listOf("steady.lunch", "steady.breathe", "steady.outside", "steady.plan"), ids(TrendPattern.Steady))
    }

    @Test
    fun nudgeReasonsFillInTheUsersOwnNumbers() {
        assertEquals(
            "You've logged 4 rough nights of sleep in a row.",
            NudgeEngine.candidates(TrendPattern.PoorSleepStreak(nights = 4)).first().reason,
        )
        assertEquals(
            "Your mood has been on the low side for 5 of the last 7 days.",
            NudgeEngine.candidates(TrendPattern.LowMoodWeek(days = 5)).first().reason,
        )
        assertEquals(
            "You've had real downtime on 1 of your last 6 check-ins.",
            NudgeEngine.candidates(TrendPattern.DecliningRecovery(downtimeDays = 1, checkIns = 6)).first().reason,
        )
        assertEquals(
            "Your energy has been low for 3 days in a row.",
            NudgeEngine.candidates(TrendPattern.LowEnergyStreak(days = 3)).first().reason,
        )
    }

    // Names used in saved and shared data

    @Test
    fun savedNamesMatchTheIosApp() {
        assertEquals(
            listOf("tension", "headache", "stomach", "tiredEyes", "restless", "heavy"),
            BodySignal.entries.map { it.rawValue },
        )
        assertEquals(
            listOf("Tight shoulders or jaw", "Headache", "Unsettled stomach", "Tired eyes", "Restless or wired", "Heavy or run down"),
            BodySignal.entries.map { it.label },
        )
        assertEquals(listOf("breathing", "lunchReminder", "breakReminder", "planTimeOff", "none"), NudgeAction.entries.map { it.rawValue })
        assertEquals(
            listOf("Medicine", "Nursing", "Law", "First response", "Technology", "Other"),
            ProfessionalField.entries.map { it.rawValue },
        )
        assertEquals(BodySignal.TIRED_EYES, BodySignal.fromRawValue("tiredEyes"))
        assertEquals(NudgeAction.PLAN_TIME_OFF, NudgeAction.fromRawValue("planTimeOff"))
        assertEquals(ProfessionalField.FIRST_RESPONSE, ProfessionalField.fromRawValue("First response"))
        assertNull(BodySignal.fromRawValue("nope"))
    }

    @Test
    fun founderPlaceholderMatchesTheIosApp() {
        assertEquals("Dr. Founder Name", FounderProfile.NAME)
        assertEquals("MD, Internal Medicine", FounderProfile.CREDENTIALS)
        assertEquals("Dr. Founder Name, MD, Internal Medicine", FounderProfile.byline)
        assertEquals(
            listOf("Built by a physician who has been there", "Why Burnout Guard exists"),
            FounderProfile.story.map { it.title },
        )
    }

    // DayKey

    @Test
    fun dayKeyReadsAndWritesPlainDates() {
        assertEquals("0987-01-05", DayKey(year = 987, month = 1, day = 5).toString())
        assertEquals(DayKey(year = 2024, month = 2, day = 29), DayKey.parse("2024-02-29"))
        assertEquals(DayKey(year = 2026, month = 3, day = 7), DayKey.parse("2026-3-7"))
        assertNull(DayKey.parse("2026-02-30"))
        assertNull(DayKey.parse("2026-13-01"))
        assertNull(DayKey.parse("2026-11"))
        assertNull(DayKey.parse("2026-11-28-01"))
        assertNull(DayKey.parse("yesterday"))
        assertNull(DayKey.parse(""))
    }

    @Test
    fun dayKeysSortByDate() {
        val days = listOf(DayKey(2026, 11, 28), DayKey(2025, 12, 31), DayKey(2026, 2, 1))
        assertEquals(listOf(DayKey(2025, 12, 31), DayKey(2026, 2, 1), DayKey(2026, 11, 28)), days.sorted())
        assertTrue(DayKey(2026, 1, 31) < DayKey(2026, 2, 1))
        assertEquals(-1, DayKey(2025, 12, 31).daysSince(DayKey(2026, 1, 1)))
        assertEquals(366, DayKey(2025, 1, 1).daysSince(DayKey(2024, 1, 1)))
    }

    @Test
    fun todayFollowsTheUsersOwnClock() {
        // 23:30 in Los Angeles on the 27th is already the 28th in UTC.
        val instant = Instant.parse("2026-11-28T07:30:00Z")
        assertEquals(DayKey(2026, 11, 27), DayKey.today(Clock.fixed(instant, ZoneId.of("America/Los_Angeles"))))
        assertEquals(DayKey(2026, 11, 28), DayKey.today(Clock.fixed(instant, ZoneId.of("UTC"))))
        assertEquals(DayKey(2026, 11, 28), DayKey.of(instant, ZoneId.of("Asia/Tokyo")))
    }

    // ISO week labels

    @Test
    fun weekLabelsFollowIsoWeeksAcrossNewYear() {
        fun label(year: Int, month: Int, day: Int): String? {
            val end = DayKey(year, month, day)
            val week = (0 until 4).map { CheckIn(day = end.adding(days = -it), sleep = 4, energy = 4, mood = 4, hadDowntime = true) }
            return AnonymousWeeklyInsight.build(week, end, null)?.week
        }
        assertEquals("2026-W48", label(2026, 11, 28))
        assertEquals("2026-W53", label(2027, 1, 1))    // Friday of the last ISO week of 2026
        assertEquals("2025-W01", label(2024, 12, 30))  // Monday that already belongs to 2025
        assertEquals("2020-W53", label(2021, 1, 3))
    }

    // Insight JSON

    @Test
    fun insightJsonLeavesOutFieldWhenNotChosen() {
        val week = (0 until 4).map { entry(it) }
        for (blank in listOf(null, "", "   ", "\n\t ")) {
            val insight = AnonymousWeeklyInsight.build(week, today, blank)!!
            assertNull(insight.field)
            assertEquals(
                """{"schema":1,"week":"2026-W48","checkInRange":"4-5","averageSleep":4,"averageEnergy":4,"averageMood":4,"downtimeRange":"3-5"}""",
                insight.toJson(),
            )
        }
    }

    @Test
    fun insightJsonWritesHalvesAndWholeNumbersLikeIos() {
        val week = (0 until 6).map { entry(it, sleep = if (it % 2 == 0) 3 else 4, downtime = it < 3) }
        val insight = AnonymousWeeklyInsight.build(week, today, "Nursing")!!
        assertEquals(
            """{"schema":1,"week":"2026-W48","field":"Nursing","checkInRange":"6-7","averageSleep":3.5,"averageEnergy":4,"averageMood":4,"downtimeRange":"3-5"}""",
            insight.toJson(),
        )
    }

    @Test
    fun insightRangesCoverEveryCount() {
        fun insight(checkIns: Int, downtimeDays: Int) =
            AnonymousWeeklyInsight.build((0 until checkIns).map { entry(it, downtime = it < downtimeDays) }, today, null)!!

        assertEquals("4-5", insight(4, 0).checkInRange)
        assertEquals("4-5", insight(5, 0).checkInRange)
        assertEquals("6-7", insight(6, 0).checkInRange)
        assertEquals("6-7", insight(7, 0).checkInRange)
        assertEquals("0-2", insight(7, 2).downtimeRange)
        assertEquals("3-5", insight(7, 3).downtimeRange)
        assertEquals("3-5", insight(7, 5).downtimeRange)
        assertEquals("6-7", insight(7, 6).downtimeRange)
    }
}
