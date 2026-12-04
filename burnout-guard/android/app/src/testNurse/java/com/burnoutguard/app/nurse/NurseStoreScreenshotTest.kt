package com.burnoutguard.app.nurse

import com.burnoutguard.app.STORE_SCREENSHOT_HOUR
import com.burnoutguard.app.StoreSamples
import com.burnoutguard.app.StoreScreenshotTest
import com.burnoutguard.app.WidgetPreviewScreenshotTest
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.core.MatchGame
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.TrendPattern
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfEngine
import com.burnoutguard.core.WhatIfKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Nurse Burnout Guard's Google Play screenshots: the same six screens as Burnout
 * Guard's, drawn with the nurse flavor's resources and content, into
 * android/store/screenshots/nurse (the build sets storeScreenshotDir for the nurse tests).
 */
class NurseStoreScreenshotTest : StoreScreenshotTest() {
    override val data: StoreSamples get() = NurseStoreSampleData

    @Test
    override fun sampleDataGivesTheStatesThePicturesNeed() {
        val data = NurseStoreSampleData
        val review = data.weekReview
        assertEquals(WeekReview.Headline.LIGHTER, review.headline)
        assertEquals(WeekReview.Focus.LUNCH, review.focus)
        assertEquals(7, review.checkIns)
        assertEquals(4, review.shiftsWorked)
        assertTrue(review.nightShifts > 0 && review.longShifts > 0 && review.stayedLateShifts > 0)
        assertTrue(data.report.patterns.first() is TrendPattern.MissedBreaks)
        // Today's picture shows the nurse break reminder button.
        assertEquals(NudgeAction.BREAK_REMINDER, data.nudge.action)
        assertTrue(data.outlook is Outlook.Ready)
        assertTrue(data.lunch is WhatIf.Ready)
    }

    /** Today, scrolled to the "Unwind for a minute" card. */
    @Test
    fun unwind() = shoot(
        "7-unwind",
        tab = 0,
        prepare = { compose.onNodeWithText("in a row", substring = true).performScrollTo() },
    ) {
        val data = this.data
        TodayScreen(
            today = data.today,
            checkIn = data.checkIns.last(),
            nudge = data.nudge,
            streak = data.report.checkInStreak,
            outlook = data.outlook,
            errorMessage = null,
            onDismissError = {},
            onStartCheckIn = {},
            onStartBreathing = {},
            onScheduleLunch = { true },
            onScheduleBreak = { null },
            // A fixed time of day, so the nurse app's header art is the same on every run.
            hour = STORE_SCREENSHOT_HOUR,
        )
    }

    /** Calm match mid-game: two pairs found and one card turned over. */
    @Test
    fun calmMatch() {
        val deck = MatchGame(CALM_MATCH_SEED).symbols
        fun flip(index: Int) = compose.onNodeWithContentDescription("Card ${index + 1}, face down").performClick()
        shoot(
            "8-calm-match",
            prepare = {
                for (pair in listOf(1, 4)) deck.indices.filter { deck[it] == pair }.forEach(::flip)
                flip(deck.indexOfFirst { it == 2 })
            },
        ) {
            CalmMatchScreen(onClose = {}, newSeed = { CALM_MATCH_SEED }, reduceMotion = true)
        }
    }

    private companion object {
        const val CALM_MATCH_SEED = 20261129L
    }
}

/** The widget picker preview of Nurse Burnout Guard: android/store/widget-preview-nurse-light.png and -dark.png. */
class NurseWidgetPreviewScreenshotTest : WidgetPreviewScreenshotTest() {
    override val fileName: String = "widget-preview-nurse"
}

/**
 * Six weeks of mornings for a hospital nurse: mostly 12-hour day shifts with the odd
 * night, meal breaks often missed, days off at the weekend, a couple of missed
 * mornings, and a lighter week just gone. Each check-in answers about yesterday.
 */
object NurseStoreSampleData : StoreSamples {
    /** A Sunday, the day the week in review arrives. */
    override val today = DayKey(2026, 11, 29)

    private data class Day(
        val sleep: Int, val energy: Int, val mood: Int, val downtime: Boolean,
        val shift: ShiftType, val length: ShiftLength? = null, val meal: Boolean? = null, val late: Boolean? = null,
        val signals: Int = 0,
    )

    /** Monday to Sunday. */
    private val usualWeek = listOf(
        Day(3, 3, 3, downtime = true, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = false, signals = 1),
        Day(3, 3, 3, downtime = false, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = true, signals = 1),
        Day(3, 3, 4, downtime = true, ShiftType.DAY, ShiftLength.UP_TO_8, meal = true, late = false),
        Day(3, 3, 3, downtime = false, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true, signals = 1),
        Day(3, 4, 4, downtime = true, ShiftType.DAY, ShiftLength.ABOUT_10, meal = true, late = false),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
    )

    /** The week just gone (Monday Nov 23 to today): lighter, with a day off mid-week, but meal breaks still missed. */
    private val lastSevenDays = listOf(
        Day(3, 3, 4, downtime = true, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = true),
        Day(3, 3, 3, downtime = false, ShiftType.DAY, ShiftLength.TWELVE_PLUS, meal = false, late = false, signals = 1),
        Day(4, 3, 4, downtime = true, ShiftType.OFF),
        Day(3, 3, 3, downtime = true, ShiftType.NIGHT, ShiftLength.TWELVE_PLUS, meal = false, late = true),
        Day(4, 4, 4, downtime = true, ShiftType.DAY, ShiftLength.UP_TO_8, meal = true, late = false),
        Day(4, 4, 5, downtime = true, ShiftType.OFF),
        Day(4, 4, 4, downtime = true, ShiftType.OFF),
    )

    private val signalOrder = listOf(BodySignal.TENSION, BodySignal.TIRED_EYES, BodySignal.HEADACHE)

    override val checkIns: List<CheckIn> = (41 downTo 0).mapNotNull { ago ->
        if (ago == 30 || ago == 17) return@mapNotNull null // missed mornings
        val day = today.adding(-ago)
        val weekdayIndex = day.date.dayOfWeek.value - 1
        val base = if (ago <= 6) lastSevenDays[weekdayIndex] else usualWeek[weekdayIndex]
        // A little week-to-week variation, so the chart doesn't repeat exactly.
        val wobble = if (ago > 6 && (ago / 7) % 2 == 1 && weekdayIndex in 1..3) -1 else 0
        CheckIn(
            day = day,
            sleep = (base.sleep + wobble).coerceIn(1, 5),
            energy = base.energy,
            mood = (base.mood + if (ago % 9 == 4) -1 else 0).coerceIn(1, 5),
            bodySignals = signalOrder.take(base.signals).toSet(),
            hadDowntime = base.downtime,
            tookLunchBreak = base.meal,
            shift = base.shift,
            shiftLength = base.length,
            stayedLate = base.late,
        )
    }

    override val breathingDays: List<DayKey> = listOf(1, 3, 4, 8, 12, 15, 22).map { today.adding(-it) }

    override val report = TrendAnalyzer.report(checkIns, today)
    override val nudge = NudgeEngine.nudge(report)
    override val outlook = OutlookEngine.outlook(checkIns, today)
    override val lunch = WhatIfEngine.habit(WhatIfKind.LUNCH, checkIns, today, breathingDays)
    override val weekReview = WeekReview.make(checkIns, breathingDays, today)
}
