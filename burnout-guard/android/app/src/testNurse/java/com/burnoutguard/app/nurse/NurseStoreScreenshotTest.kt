package com.burnoutguard.app.nurse

import com.burnoutguard.app.STORE_SCREENSHOT_HOUR
import com.burnoutguard.app.StoreSamples
import com.burnoutguard.app.StoreScreenshotTest
import com.burnoutguard.app.WidgetPreviewScreenshotTest
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.semantics.SemanticsActions
import com.burnoutguard.app.ui.screens.BurnoutMapScreen
import com.burnoutguard.app.ui.screens.CalmMatchScreen
import com.burnoutguard.app.ui.screens.ResearchChartsScreen
import com.burnoutguard.core.BreakAccess
import com.burnoutguard.core.CareSetting
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.WorkChange
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.WhatHelpsScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.ShiftSleepScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import java.time.ZoneId
import java.time.ZonedDateTime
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
        // Framed as before the burnout map card was added below it.
        prepare = { scrollToTop("Unwind for a minute", 935f) },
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

    /** The burnout map: a hospital nurse's latest result, with a trail of six earlier ones. */
    @Test
    fun burnoutMap() = shoot("9-burnout-map", prepare = { scrollToTop("Your burnout map", 75f, fromBottom = true) }) {
        BurnoutMapScreen(BurnoutMapSamples.record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {})
    }

    /** "What the research shows": the staffing curve and the start of the forest plot. */
    @Test
    fun researchCharts() = shoot(
        "10-research-charts",
        prepare = { scrollToTop("Every extra patient adds up", 170f) },
    ) {
        ResearchChartsScreen(onBack = {})
    }

    /** Good news from the research: the first finding cards. */
    @Test
    fun goodNews() = shoot("11-good-news", prepare = { scrollToTop("It gets lighter with experience", 640f) }) {
        ResearchChartsScreen(onBack = {})
    }

    /** Hard truths from the research, with the 2019 to 2021 comparison. */
    @Test
    fun hardTruths() = shoot(
        "12-hard-truths",
        prepare = {
            compose.onNodeWithText("Hard truths").performClick()
            compose.waitForIdle()
            scrollToTop("About half of US nurses felt burned out often in 2021", 640f)
        },
    ) {
        ResearchChartsScreen(onBack = {})
    }

    /** "Where you could be": the sample nurse planning 5 practice days, better breaks, shorter shifts and a 40-hour week. */
    @Test
    fun whereYouCouldBe() = shoot("13-where-you-could-be", prepare = { scrollToTop("Where you could be", 120f) }) {
        val record = BurnoutMapSamples.record.copy(plan = NurseMapPlan(5, listOf(WorkChange.BREAKS, WorkChange.SHIFT, WorkChange.HOURS)))
        BurnoutMapScreen(record, onRetake = {}, onOpenStep = {}, onHowItWorks = {}, onBack = {})
    }

    /** "What helps you most": the sample nurse's ranked list, with better breaks already in the plan. */
    @Test
    fun whatHelps() = shoot("14-what-helps") {
        val record = BurnoutMapSamples.record.copy(plan = NurseMapPlan(3, listOf(WorkChange.BREAKS)))
        WhatHelpsScreen(record, onBack = {})
    }

    /** The free burnout snapshot: the sample nurse's first map result, before the paywall. */
    @Test
    fun snapshot() = shoot("15-snapshot") {
        SnapshotScreen(NurseHookSamples.firstResult, today = data.today, onStartPlan = {}, onNotNow = {})
    }

    /** The personal paywall: "Your 12-week plan is ready", from the sample nurse's map and plan. */
    @Test
    fun yourPlanPaywall() = shoot("16-your-plan-paywall") {
        PaywallScreen(
            plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
            onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
            onDebugBypass = {}, onDismissError = {},
            nurseMap = NurseHookSamples.firstResult, today = data.today,
        )
    }

    /** The shift sleep planner: a night shift, 19:00 to 07:00, with a 30-minute commute. */
    @Test
    fun shiftSleep() = shoot("17-shift-sleep", prepare = { scrollToTop("Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.", 170f) }) {
        ShiftSleepScreen(
            saved = NurseHookSamples.nightShift, latestShift = null, onChange = { emptyMap() },
            onOpenSource = {}, onBack = {}, now = NurseHookSamples.now,
        )
    }

    /** Scrolls the screen so [text] sits [margin] px below the top of the window. */
    private fun scrollToTop(text: String, margin: Float, fromBottom: Boolean = false) {
        compose.onNodeWithText(text).performScrollTo()
        compose.waitForIdle()
        val bounds = compose.onNodeWithText(text).fetchSemanticsNode().boundsInRoot
        val top = if (fromBottom) bounds.bottom else bounds.top
        compose.onNode(hasScrollAction()).performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, top - margin) }
    }

    private companion object {
        const val CALM_MATCH_SEED = 20261129L
    }
}

/** A hospital nurse who has used the map every few weeks since the summer. */
object BurnoutMapSamples {
    val profile = NurseProfile(
        NurseSex.FEMALE, age = 31, yearsInNursing = 6, hoursPerWeek = 46, setting = CareSetting.HOSPITAL,
        directCare = true, shiftLength = ShiftLength.TWELVE_PLUS, breaks = BreakAccess.SOMETIMES, patientsPerNurse = 6,
    )

    /** (days before the store screenshots' day, the seven answers), oldest first. */
    private val history = listOf(
        112 to listOf(1, 1, 1, 2, 1, 1, 1),
        93 to listOf(2, 1, 1, 2, 2, 1, 1),
        72 to listOf(2, 2, 1, 2, 2, 2, 1),
        51 to listOf(2, 2, 2, 2, 3, 2, 2),
        37 to listOf(3, 3, 3, 2, 3, 3, 2),
        22 to listOf(3, 3, 2, 2, 3, 2, 3),
        3 to listOf(2, 2, 2, 2, 3, 2, 2),
    )

    val record: NurseMapRecord = history.foldIndexed(NurseMapRecord()) { i, record, (ago, answers) ->
        // Hours crept up over the summer, then came back down a little.
        val hours = listOf(36, 40, 48, 58, 64, 54, 46)[i]
        val p = profile.copy(hoursPerWeek = hours)
        val e = NurseMap.evaluate(p, answers)
        record.adding(profile, NurseMapResult(NurseStoreSampleData.today.adding(-ago), e.cbiScore, e.likelihood, e.percentile, e.level, comparison = 3))
    }
}

/** The snapshot, paywall and shift sleep planner pictures (docs/NURSE-HOOK.md). */
object NurseHookSamples {
    /** The sample nurse's latest result, as a first (and only) one. */
    val firstResult: NurseMapRecord get() = NurseMapRecord().adding(BurnoutMapSamples.profile, BurnoutMapSamples.record.latest!!)

    /** Late morning on the store screenshots' day. */
    val now: ZonedDateTime = ZonedDateTime.of(2026, 11, 29, 10, 0, 0, 0, ZoneId.of("America/New_York"))

    /** Tonight's night shift, 19:00 to 07:00, 30 minutes from home. */
    val nightShift = ShiftSleepSettings(ShiftSleepKind.NIGHT, NurseStoreSampleData.today, 19 * 60, 7 * 60, 30)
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
