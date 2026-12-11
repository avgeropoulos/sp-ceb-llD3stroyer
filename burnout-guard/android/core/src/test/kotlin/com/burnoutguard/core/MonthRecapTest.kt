package com.burnoutguard.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The same examples as the iOS MonthRecapTests (docs/NURSE-MONTH.md part 1). */
class MonthRecapTest {
    private val today = DayKey(2026, 12, 24)

    private fun day(d: Int, month: Int = 12, year: Int = 2026) = DayKey(year, month, d)

    private fun entry(
        day: DayKey,
        sleep: Int = 4,
        shift: ShiftType? = null,
        length: ShiftLength? = null,
        meal: Boolean? = null,
    ) = CheckIn(day = day, sleep = sleep, energy = 4, mood = 4, hadDowntime = true, tookLunchBreak = meal, shift = shift, shiftLength = length)

    private fun days(range: IntRange, month: Int = 12, sleep: Int = 4) = range.map { entry(day(it, month), sleep = sleep) }

    private fun map(score: Double, d: DayKey) = NurseMapResult(d, score, likelihood = 0.3, percentile = 50.0, level = MapLevel.WATCH)

    private fun recap(
        checkIns: List<CheckIn>,
        goodThings: List<GoodThingsEntry> = emptyList(),
        sessions: List<DayKey> = emptyList(),
        maps: List<NurseMapResult> = emptyList(),
        today: DayKey = this.today,
        hardShifts: List<DayKey> = emptyList(),
    ) = MonthRecap.make(today, checkIns, goodThings, sessions, maps, hardShifts)

    private fun good(d: DayKey, n: Int) = GoodThingsEntry(d, (0 until n).map { GoodThing("Thing $it") })

    private fun value(r: MonthRecap, label: String): String? = r.rows.firstOrNull { it.label == label }?.value

    private fun strainOf(sleep: Int) = MonthRecap.whole(entry(day(1), sleep = sleep).strain)

    // Empty and early

    @Test
    fun emptyMonth() {
        val r = recap(emptyList(), today = day(5))
        assertEquals("December", r.monthName)
        assertTrue(r.isEarly)
        assertEquals(listOf(MonthRecap.Row("Check-ins", "0 of 5 days")), r.rows)
        assertEquals("Check in a few more days to see your month take shape.", r.headline)
        assertEquals(
            "Your month, December. Check-ins: 0 of 5 days. Check in a few more days to see your month take shape.",
            r.accessibilitySummary,
        )
    }

    @Test
    fun firstOfMonthSaysOneDay() {
        val r = recap(listOf(entry(day(1))), today = day(1))
        assertEquals(listOf(MonthRecap.Row("Check-ins", "1 of 1 day")), r.rows)
    }

    @Test
    fun fewerThanThreeShowsOnlyCheckInsEvenWithOtherData() {
        val checkIns = listOf(entry(day(2), shift = ShiftType.NIGHT, length = ShiftLength.TWELVE_PLUS, meal = false), entry(day(3)))
        val r = recap(checkIns, goodThings = listOf(good(day(2), 3)), sessions = listOf(day(2)), maps = listOf(map(60.0, day(2)), map(40.0, day(3))))
        assertTrue(r.isEarly)
        assertEquals(listOf("Check-ins"), r.rows.map { it.label })
        assertEquals("2 of 24 days", r.rows[0].value)
    }

    @Test
    fun windowIsThisCalendarMonthUpToToday() {
        // November, a future December day, and last year's December do not count.
        val checkIns = days(1..3) + listOf(entry(day(30, month = 11)), entry(day(25)), entry(day(10, year = 2025)))
        assertEquals("3 of 24 days", value(recap(checkIns), "Check-ins"))
    }

    // Strain

    @Test
    fun strainUsesTrendsScoreWithoutLastMonth() {
        val checkIns = listOf(entry(day(1), sleep = 1), entry(day(2), sleep = 3), entry(day(3), sleep = 5))
        val expected = NurseMap.rounded(checkIns.sumOf { it.strain } / 3)
        assertEquals("$expected", value(recap(checkIns), "Average day strain"))
    }

    @Test
    fun strainDeltaWording() {
        assertEquals("40, about the same as last month", MonthRecap.strainValue(40.0, 1.0))
        assertEquals("40, about the same as last month", MonthRecap.strainValue(40.0, -1.0))
        assertEquals("40, up 2 from last month (tougher)", MonthRecap.strainValue(40.0, 2.0))
        assertEquals("40, down 2 from last month (lighter)", MonthRecap.strainValue(40.0, -2.0))
        assertEquals("40, about the same as last month", MonthRecap.strainValue(40.0, 1.4))
        assertEquals("40, down 2 from last month (lighter)", MonthRecap.strainValue(40.0, -1.6))
        assertEquals("40", MonthRecap.strainValue(40.4, null))
        // Halves round away from zero, like Swift: 1.5 is 2, so not "about the same".
        assertEquals("40, up 2 from last month (tougher)", MonthRecap.strainValue(40.0, 1.5))
        assertEquals("41", MonthRecap.strainValue(40.5, null))
    }

    @Test
    fun strainAgainstLastMonth() {
        val same = recap(days(20..30, month = 11) + days(1..3))
        assertEquals("${strainOf(4)}, about the same as last month", value(same, "Average day strain"))

        val heavier = recap(days(20..30, month = 11, sleep = 5) + days(1..3, sleep = 1))
        val diff = MonthRecap.whole(entry(day(1), sleep = 1).strain - entry(day(1), sleep = 5).strain)
        assertEquals("${strainOf(1)}, up $diff from last month (tougher)", value(heavier, "Average day strain"))
        assertEquals("Here's your month so far.", heavier.headline)
    }

    @Test
    fun lastMonthIsTheWholePreviousCalendarMonth() {
        // January compares with December of the year before; October does not count.
        val jan = day(10, month = 1, year = 2027)
        val checkIns = listOf(entry(day(5, month = 10), sleep = 1)) + days(1..31, month = 12, sleep = 1) +
            (1..3).map { entry(day(it, month = 1, year = 2027), sleep = 5) }
        val r = recap(checkIns, today = jan)
        assertEquals("January", r.monthName)
        assertTrue(value(r, "Average day strain")!!.contains("down"))
        assertEquals("A lighter month than the last one.", r.headline)
    }

    // Headlines, in order

    @Test
    fun headlineMapScoreFell() {
        val maps = listOf(map(54.4, day(2)), map(50.0, day(10)), map(46.4, day(20)), map(80.0, day(28, month = 11)))
        // Also lighter, 20+ days and 10+ good things: the map wins.
        val r = recap(
            days(1..30, month = 11, sleep = 1) + days(1..22, sleep = 5),
            goodThings = listOf(good(day(3), 3), good(day(4), 3), good(day(5), 3), good(day(6), 3)),
            maps = maps,
        )
        assertEquals("Your map score came down 8 points this month.", r.headline)
        assertEquals("54 to 46", value(r, "Burnout map score"))
    }

    @Test
    fun mapResultsAreOrderedByDate() {
        val r = recap(days(1..3), maps = listOf(map(46.0, day(20)), map(54.0, day(2))))
        assertEquals("54 to 46", value(r, "Burnout map score"))
        assertEquals("Your map score came down 8 points this month.", r.headline)
    }

    @Test
    fun mapFallOfFourIsNotTheHeadline() {
        val r = recap(days(1..3), maps = listOf(map(50.0, day(1)), map(46.0, day(2))))
        assertEquals("Here's your month so far.", r.headline)
        assertEquals("50 to 46", value(r, "Burnout map score"))
    }

    @Test
    fun mapRisingIsNotTheHeadline() {
        val r = recap(days(1..3), maps = listOf(map(40.0, day(1)), map(52.0, day(2))))
        assertEquals("Here's your month so far.", r.headline)
        assertEquals("40 to 52", value(r, "Burnout map score"))
    }

    @Test
    fun headlineLighterMonth() {
        val r = recap(days(1..30, month = 11, sleep = 2) + days(1..21, sleep = 4), maps = listOf(map(50.0, day(1)), map(48.0, day(2))))
        assertEquals("A lighter month than the last one.", r.headline)
    }

    @Test
    fun noLighterHeadlineWithoutLastMonth() {
        // A low strain with nothing last month is not "lighter".
        val r = recap(days(1..3, sleep = 5))
        assertEquals("${strainOf(5)}", value(r, "Average day strain"))
        assertEquals("Here's your month so far.", r.headline)
    }

    @Test
    fun headlineStrongHabit() {
        val r = recap(days(1..30, month = 11) + days(1..20), goodThings = listOf(good(day(1), 3), good(day(2), 3), good(day(3), 3), good(day(4), 1)))
        assertEquals("You checked in on 20 days this month. That's a strong habit.", r.headline)
    }

    @Test
    fun headlineGoodThings() {
        val r = recap(days(1..19), goodThings = listOf(good(day(1), 3), good(day(2), 3), good(day(3), 3), good(day(4), 1)))
        assertEquals("10 good things noted this month.", r.headline)
        assertEquals("10 noted", value(r, "Three good things"))
    }

    @Test
    fun headlineOtherwise() {
        val r = recap(days(1..19), goodThings = listOf(good(day(1), 3), good(day(2), 3), good(day(3), 3)))
        assertEquals("Here's your month so far.", r.headline)
    }

    // Rows

    @Test
    fun rowHiding() {
        val r = recap(days(1..3))
        assertFalse(r.isEarly)
        assertEquals(listOf("Check-ins", "Average day strain"), r.rows.map { it.label })
    }

    @Test
    fun allRowsInOrder() {
        val checkIns = listOf(
            entry(day(1), shift = ShiftType.NIGHT, length = ShiftLength.TWELVE_PLUS, meal = false),
            entry(day(2), shift = ShiftType.NIGHT, length = ShiftLength.ABOUT_10, meal = true),
            entry(day(3), shift = ShiftType.DAY, length = ShiftLength.TWELVE_PLUS),
            entry(day(4), shift = ShiftType.OFF),
            entry(day(30, month = 11), shift = ShiftType.NIGHT, length = ShiftLength.TWELVE_PLUS, meal = true),
        )
        val r = recap(
            checkIns,
            goodThings = listOf(good(day(2), 2), good(day(29, month = 11), 3)),
            sessions = listOf(day(1), day(3), day(3), day(30, month = 11), day(25)),
            maps = listOf(map(60.0, day(1)), map(57.0, day(4)), map(70.0, day(30, month = 11))),
        )
        assertEquals(
            listOf("Check-ins", "Average day strain", "Shifts", "Meal breaks", "Three good things", "Recovery sessions", "Burnout map score"),
            r.rows.map { it.label },
        )
        assertTrue(r.rows.size <= 7)
        assertEquals("4 of 24 days", value(r, "Check-ins"))
        assertEquals("3 shifts: 2 nights, 2 of them 12 hours or longer", value(r, "Shifts"))
        assertEquals("1 of 2 shifts", value(r, "Meal breaks"))
        assertEquals("2 noted", value(r, "Three good things"))
        assertEquals("2", value(r, "Recovery sessions"))
        assertEquals("60 to 57", value(r, "Burnout map score"))
        assertTrue(r.accessibilitySummary.startsWith("Your month, December. Here's your month so far. Check-ins: 4 of 24 days."))
    }

    @Test
    fun hardShiftsComeAfterGoodThingsOnlyWhenThereAreSome() {
        val base = days(1..3)
        assertNull(value(recap(base), "Hard shifts"))
        // Only this month's entries count, once per date.
        val r = recap(
            base, goodThings = listOf(good(day(2), 1)), sessions = listOf(day(2)),
            hardShifts = listOf(day(2), day(2), day(20), day(28, month = 11), day(25)),
        )
        assertEquals("2", value(r, "Hard shifts"))
        assertEquals(listOf("Check-ins", "Average day strain", "Three good things", "Hard shifts", "Recovery sessions"), r.rows.map { it.label })
        assertEquals("1", value(recap(base, hardShifts = listOf(day(1))), "Hard shifts"))
        // Not counted while early in the month.
        assertNull(value(recap(days(1..2), hardShifts = listOf(day(1))), "Hard shifts"))
        // With every row, the map row drops off at 7 rows.
        val full = recap(
            listOf(entry(day(1), shift = ShiftType.NIGHT, meal = false)) + days(2..3),
            goodThings = listOf(good(day(2), 1)), sessions = listOf(day(2)),
            maps = listOf(map(60.0, day(1)), map(57.0, day(4))), hardShifts = listOf(day(3)),
        )
        assertEquals(listOf("Check-ins", "Average day strain", "Shifts", "Meal breaks", "Three good things", "Hard shifts", "Recovery sessions"), full.rows.map { it.label })
    }

    @Test
    fun singularShiftWording() {
        val checkIns = listOf(entry(day(1), shift = ShiftType.NIGHT, meal = true)) + days(2..3)
        val r = recap(checkIns)
        assertEquals("1 shift: 1 night, 0 of them 12 hours or longer", value(r, "Shifts"))
        assertEquals("1 of 1 shift", value(r, "Meal breaks"))
    }

    @Test
    fun oneMapResultHidesMapRow() {
        assertNull(value(recap(days(1..3), maps = listOf(map(60.0, day(1)))), "Burnout map score"))
    }

    @Test
    fun everyMonthHasItsName() {
        val names = (1..12).map { recap(emptyList(), today = DayKey(2026, it, 1)).monthName }
        assertEquals(MonthRecap.MONTH_NAMES, names)
        assertEquals("December", recap(emptyList(), today = day(1)).monthName)
    }

    @Test
    fun noEmDashes() {
        val r = recap(days(1..30, month = 11) + days(1..3), goodThings = listOf(good(day(1), 1)), sessions = listOf(day(1)))
        val all = (listOf(r.headline, r.accessibilitySummary) + r.rows.flatMap { listOf(it.label, it.value) }).joinToString("")
        assertFalse(all.contains('—'))
        assertFalse(MonthRecap.EARLY_LINE.contains('—'))
    }
}
