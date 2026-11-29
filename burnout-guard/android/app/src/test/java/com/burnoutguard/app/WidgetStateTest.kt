package com.burnoutguard.app

import com.burnoutguard.app.widget.WidgetRefreshWorker
import com.burnoutguard.app.widget.WidgetState
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Test

/** PRODUCT-v3 widget: never scores, moods or nudges; the streak only from 2 mornings. */
class WidgetStateTest {
    private val today = DayKey(2026, 11, 29)

    private fun checkIn(day: DayKey) = CheckIn(
        day = day, sleep = 1, energy = 1, mood = 1, bodySignals = setOf(BodySignal.HEADACHE), hadDowntime = false,
    )

    @Test
    fun notCheckedInShowsGoodMorningWhateverTheStreak() {
        assertEquals(WidgetState.NotCheckedIn, WidgetState.of(checkedInToday = false, streak = 0))
        assertEquals(WidgetState.NotCheckedIn, WidgetState.of(checkedInToday = false, streak = 12))
    }

    @Test
    fun streakIsHiddenBelowTwo() {
        assertEquals(WidgetState.CheckedIn(streak = null), WidgetState.of(checkedInToday = true, streak = 0))
        assertEquals(WidgetState.CheckedIn(streak = null), WidgetState.of(checkedInToday = true, streak = 1))
        assertEquals(WidgetState.CheckedIn(streak = 2), WidgetState.of(checkedInToday = true, streak = 2))
        assertEquals(WidgetState.CheckedIn(streak = 30), WidgetState.of(checkedInToday = true, streak = 30))
    }

    @Test
    fun fromCheckIns() {
        assertEquals(WidgetState.NotCheckedIn, WidgetState.of(emptyList(), today))
        // Yesterday and the day before, but not today yet.
        val upToYesterday = listOf(checkIn(today.adding(-2)), checkIn(today.adding(-1)))
        assertEquals(WidgetState.NotCheckedIn, WidgetState.of(upToYesterday, today))
        assertEquals(WidgetState.CheckedIn(streak = 3), WidgetState.of(upToYesterday + checkIn(today), today))
        // A gap breaks the streak.
        assertEquals(WidgetState.CheckedIn(streak = null), WidgetState.of(listOf(checkIn(today.adding(-2)), checkIn(today)), today))
    }

    @Test
    fun theStateHoldsNothingButTheStreak() {
        // A guard against someone adding scores or moods to what the widget can show.
        val fields = WidgetState.CheckedIn::class.java.declaredFields.filterNot { it.isSynthetic || it.name.startsWith("$") || java.lang.reflect.Modifier.isStatic(it.modifiers) }
        assertEquals(listOf("streak"), fields.map { it.name })
    }

    @Test
    fun midnightRefreshRunsJustAfterLocalMidnight() {
        val zone = ZoneId.of("America/New_York")
        val evening = ZonedDateTime.of(2026, 11, 29, 21, 15, 0, 0, zone)
        assertEquals(ZonedDateTime.of(2026, 11, 30, 0, 1, 0, 0, zone), WidgetRefreshWorker.nextRun(evening))
        val justAfter = ZonedDateTime.of(2026, 11, 30, 0, 1, 30, 0, zone)
        assertEquals(ZonedDateTime.of(2026, 12, 1, 0, 1, 0, 0, zone), WidgetRefreshWorker.nextRun(justAfter))
    }

    @Test
    fun widgetAndRecapOpenTheirScreens() {
        assertEquals(com.burnoutguard.app.ui.Routes.CHECK_IN, MainActivity.routeFor("checkin"))
        assertEquals(com.burnoutguard.app.ui.Routes.TRENDS, MainActivity.routeFor("trends"))
        assertEquals(null, MainActivity.routeFor(null))
        assertEquals(null, MainActivity.routeFor("somewhere"))
    }
}
