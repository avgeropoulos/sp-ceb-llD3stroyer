package com.burnoutguard.app.nurse

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.MainActivity
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.MonthRecapCard
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.app.widget.NextShiftWidget
import com.burnoutguard.app.widget.NextShiftWidgetAccess
import com.burnoutguard.app.widget.NextShiftWidgetState
import com.burnoutguard.app.widget.NextShiftWidgetText
import com.burnoutguard.app.widget.WidgetRefreshWorker
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsEntry
import com.burnoutguard.core.MonthRecap
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.TrendAnalyzer
import java.io.File
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Your month on Insights and the Next shift widget (docs/NURSE-MONTH.md). */
@RunWith(AndroidJUnit4::class)
class NurseMonthTest {
    @get:Rule
    val compose = createComposeRule()

    private val context: Context get() = ApplicationProvider.getApplicationContext()
    private val zone = ZoneId.of("America/New_York")
    /** Saturday, Dec 5, late morning. */
    private val now = ZonedDateTime.of(2026, 12, 5, 10, 0, 0, 0, zone)
    private val today = DayKey(2026, 12, 5)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun roster(vararg shifts: RosterShift) = shifts.fold(ShiftRoster()) { r, s -> r.setting(s.date, s) }
    private fun night(daysFromToday: Int) = RosterShift.defaults(today.adding(daysFromToday), ShiftSleepKind.NIGHT)
    /** The widget's words with its no-break spaces (between a time and AM or PM) shown as plain spaces. */
    private fun text(state: NextShiftWidgetState) = NextShiftWidgetText.of(context, state).let { t ->
        fun plain(s: String) = s.replace('\u00A0', ' ')
        t.copy(title = plain(t.title), headline = plain(t.headline), lines = t.lines.map(::plain), contentDescription = plain(t.contentDescription))
    }
    private val commute = ShiftSleepSettings.DEFAULT_COMMUTE

    // -----------------------------------------------------------------------------------------
    // Your month
    // -----------------------------------------------------------------------------------------

    private fun checkIn(day: DayKey, shift: ShiftType? = null) =
        CheckIn(day = day, sleep = 4, energy = 4, mood = 4, hadDowntime = true, shift = shift, tookLunchBreak = if (shift == ShiftType.NIGHT) true else null)

    @Test
    fun monthCardSitsAboveTheSwitchAndReadsAsOneSummary() {
        val checkIns = (1..5).map { checkIn(today.adding(1 - it), if (it == 1) ShiftType.NIGHT else null) }
        val goodThings = listOf(GoodThingsEntry(today, listOf(GoodThing("A colleague helped me"))))
        val recap = MonthRecap.make(today, checkIns, goodThings, listOf(today), emptyList())
        compose.setContent {
            BurnoutGuardTheme(nurse = true) {
                InsightsTabScreen(
                    page = InsightsPage.TRENDS, onPage = {}, onOpenSettings = {},
                    checkIns = checkIns, today = today, report = TrendAnalyzer.report(checkIns, today), weekReview = null,
                    onOpenWeekReview = {}, outlook = OutlookEngine.outlook(checkIns, today), savedField = "Nursing",
                    onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {},
                    goodThings = goodThings, sessions = listOf(today),
                )
            }
        }
        assertEquals(
            "Your month, December. Here's your month so far. Check-ins: 5 of 5 days. Average day strain: ${MonthRecap.strainValue(checkIns.first().strain, null)}. " +
                "Shifts: 1 shift: 1 night, 0 of them 12 hours or longer. Meal breaks: 1 of 1 shift. Three good things: 1 noted. Recovery sessions: 1.",
            recap.accessibilitySummary,
        )
        val card = compose.onNodeWithContentDescription(recap.accessibilitySummary)
        card.assertIsDisplayed()
        // One summary: the rows are not separate nodes for TalkBack.
        compose.onNodeWithText("Recovery sessions").assertDoesNotExist()
        val cardNode = card.fetchSemanticsNode()
        val cardBottom = cardNode.positionInRoot.y + cardNode.size.height
        val switchTop = compose.onNodeWithText(context.getString(R.string.tab_trends)).fetchSemanticsNode().positionInRoot.y
        assertTrue("the card ($cardBottom) is above the Trends | Outlook switch ($switchTop)", cardBottom <= switchTop)
        assertEquals(MonthRecap.TITLE, context.getString(R.string.month_title))
    }

    @Test
    fun earlyMonthShowsOnlyCheckInsAndTheLine() {
        val recap = MonthRecap.make(DayKey(2026, 12, 2), listOf(checkIn(DayKey(2026, 12, 1))), emptyList(), emptyList(), emptyList())
        compose.setContent { BurnoutGuardTheme(nurse = true) { MonthRecapCard(recap) } }
        compose.onNodeWithContentDescription(
            "Your month, December. Check-ins: 1 of 2 days. Check in a few more days to see your month take shape.",
        ).assertIsDisplayed()
        assertTrue(recap.isEarly)
        assertEquals(1, recap.rows.size)
    }

    // -----------------------------------------------------------------------------------------
    // Next shift widget: state and words
    // -----------------------------------------------------------------------------------------

    @Test
    fun withANextShift() {
        // Tuesday's night shift, 19:00 to 07:00, 30 minutes from home.
        val state = NextShiftWidgetState.of(roster(night(3)), commute, hasAccess = true, now = now)
        assertTrue(state is NextShiftWidgetState.Next)
        val t = text(state)
        assertEquals("Next shift", t.title)
        assertEquals("Night, Tue 7:00 PM", t.headline)
        assertEquals(listOf("Sleep 8:00 AM to 3:00 PM", "Last caffeine 2:00 AM"), t.lines)
        assertEquals("Next shift: Night, Tuesday 7:00 PM. Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.", t.contentDescription)
    }

    @Test
    fun aDayShiftSleepsTheNightBefore() {
        val day = RosterShift.defaults(today.adding(1), ShiftSleepKind.DAY)
        val t = text(NextShiftWidgetState.of(roster(day), commute, hasAccess = true, now = now))
        assertEquals("Day, Sun 7:00 AM", t.headline)
        assertEquals(listOf("Sleep 10:30 PM to 5:30 AM", "Last caffeine 4:30 PM"), t.lines)
    }

    @Test
    fun withNoScheduledShift() {
        val t = text(NextShiftWidgetState.of(ShiftRoster(), commute, hasAccess = true, now = now))
        assertEquals("Add your shifts", t.headline)
        assertEquals(listOf("Plan sleep around every shift."), t.lines)
        assertEquals("Add your shifts. Plan sleep around every shift.", t.contentDescription)
        // A shift more than 13 days ahead is not planned yet.
        assertEquals(NextShiftWidgetState.AddShifts, NextShiftWidgetState.of(roster(night(14)), commute, hasAccess = true, now = now))
    }

    @Test
    fun withoutAccessIsTheSameAsNoShift() {
        val state = NextShiftWidgetState.of(roster(night(3)), commute, hasAccess = false, now = now)
        assertEquals(NextShiftWidgetState.AddShifts, state)
        assertEquals(text(NextShiftWidgetState.AddShifts), text(state))
    }

    @Test
    fun theNextShiftMovesOnOnceItStarts() {
        val r = roster(night(0), night(3))
        assertEquals("Night, Sat 7:00 PM", text(NextShiftWidgetState.of(r, commute, true, now)).headline)
        assertEquals("Night, Tue 7:00 PM", text(NextShiftWidgetState.of(r, commute, true, now.withHour(19))).headline)
    }

    @Test
    fun theCommuteMovesTheSleepTimes() {
        val t = text(NextShiftWidgetState.of(roster(night(3)), 60, hasAccess = true, now = now))
        assertEquals(listOf("Sleep 8:30 AM to 3:30 PM", "Last caffeine 2:30 AM"), t.lines)
    }

    @Test
    fun timesDoNotBreakBeforeAmOrPm() {
        val raw = NextShiftWidgetText.of(context, NextShiftWidgetState.of(roster(night(3)), commute, true, now))
        assertEquals("Night, Tue 7:00\u00A0PM", raw.headline)
        assertEquals("Next shift: Night, Tuesday 7:00 PM. Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.", raw.contentDescription)
    }

    @Test
    fun noEmDashes() {
        val all = listOf(
            text(NextShiftWidgetState.of(roster(night(3)), commute, true, now)),
            text(NextShiftWidgetState.AddShifts),
        ).flatMap { listOf(it.title, it.headline, it.contentDescription) + it.lines }
        assertFalse(all.any { it.contains('—') })
    }

    // -----------------------------------------------------------------------------------------
    // Next shift widget: refresh, tap and access
    // -----------------------------------------------------------------------------------------

    @Test
    fun redrawsWhenTheNextShiftStartsOrWithinSixHours() {
        val soon = now.plusHours(2)
        assertEquals(soon.plusMinutes(1), WidgetRefreshWorker.nextShiftRun(soon, now))
        assertEquals(now.plusHours(6), WidgetRefreshWorker.nextShiftRun(now.plusDays(3), now))
        assertEquals(now.plusHours(6), WidgetRefreshWorker.nextShiftRun(null, now))
    }

    @Test
    fun tapOpensTheSleepTab() {
        val intent = NextShiftWidget.sleepIntent(context)
        assertEquals(Notifications.OPEN_SLEEP, intent.getStringExtra(Notifications.EXTRA_OPEN))
        assertEquals(Routes.SLEEP, MainActivity.routeFor(Notifications.OPEN_SLEEP))
    }

    @Test
    fun accessIsSavedForTheWidget() {
        assertFalse(NextShiftWidgetAccess.get(context))
        assertTrue(NextShiftWidgetAccess.set(context, true))
        assertTrue(NextShiftWidgetAccess.get(context))
        assertFalse("unchanged", NextShiftWidgetAccess.set(context, true))
        assertTrue(NextShiftWidgetAccess.set(context, false))
    }

    @Test
    fun widgetIsDeclaredInTheNurseApp() {
        val receivers = context.packageManager
            .getPackageInfo(context.packageName, android.content.pm.PackageManager.GET_RECEIVERS).receivers.orEmpty()
            .map { it.name }
        assertTrue(receivers.contains("com.burnoutguard.app.widget.NextShiftWidgetReceiver"))
        // The check-in widget stays too.
        assertTrue(receivers.contains("com.burnoutguard.app.widget.BurnoutGuardWidgetReceiver"))
    }
}

/**
 * The Next shift widget drawn from its picker layout, light and dark, into android/store
 * (widget-preview-next-shift-*.png), plus the "Add your shifts" state for a look.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class NextShiftWidgetPreviewScreenshotTest {
    private fun shoot(name: String, night: Boolean, empty: Boolean = false) {
        val dir = System.getProperty("widgetPreviewDir")?.let(::File)
        assumeTrue(dir != null)
        val context = ApplicationProvider.getApplicationContext<Context>()
        val config = android.content.res.Configuration(context.resources.configuration).apply {
            uiMode = (uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK.inv()) or
                if (night) android.content.res.Configuration.UI_MODE_NIGHT_YES else android.content.res.Configuration.UI_MODE_NIGHT_NO
        }
        val themed = context.createConfigurationContext(config)
        val view = LayoutInflater.from(themed).inflate(R.layout.widget_next_shift_preview, null) as ViewGroup
        if (empty) {
            // The same words and colours as NextShiftWidget's "Add your shifts".
            val t = NextShiftWidgetText.of(themed, NextShiftWidgetState.AddShifts)
            (view.getChildAt(0) as TextView).visibility = View.GONE
            (view.getChildAt(1) as TextView).apply {
                text = t.headline
                setTextColor(themed.getColor(R.color.widget_sleep_ink))
            }
            (view.getChildAt(2) as TextView).text = t.lines.single()
            (view.getChildAt(3) as TextView).visibility = View.GONE
        }
        val density = themed.resources.displayMetrics.density
        // About two by two cells on a phone.
        val width = (170 * density).toInt()
        val height = (170 * density).toInt()
        view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        view.layout(0, 0, width, height)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        dir!!.mkdirs()
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    @Config(qualifiers = "xxhdpi")
    fun light() = shoot("widget-preview-next-shift-light", night = false)

    @Test
    @Config(qualifiers = "xxhdpi")
    fun dark() = shoot("widget-preview-next-shift-dark", night = true)

    @Test
    @Config(qualifiers = "xxhdpi")
    fun addYourShifts() = shoot("widget-preview-next-shift-empty-light", night = false, empty = true)
}
