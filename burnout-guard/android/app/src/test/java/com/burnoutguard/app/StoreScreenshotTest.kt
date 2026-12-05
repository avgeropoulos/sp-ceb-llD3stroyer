package com.burnoutguard.app

import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.LayoutInflater
import android.view.View
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.ui.Alignment
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.NURSE_TAB_ROUTES
import com.burnoutguard.app.ui.NurseTabBar
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.OutlookScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.TrendsScreen
import com.burnoutguard.app.ui.screens.WeekReviewScreen
import com.burnoutguard.app.ui.screens.WhatIfScreen
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.TrendReport
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfEngine
import com.burnoutguard.core.WhatIfKind
import java.io.File
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Google Play phone screenshots (PRODUCT-v3 "Store readiness"): light theme,
 * sample data, exactly 1080 x 1920 px (432 x 768 dp at 400 dpi, 2.5x), written to
 * android/store/screenshots as 1-today.png to 6-week-review.png. Nurse Burnout
 * Guard's (com.burnoutguard.app.nurse.NurseStoreScreenshotTest) go to
 * android/store/screenshots/nurse, with its own sample data.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w432dp-h768dp-400dpi")
open class StoreScreenshotTest {
    /** The made-up data in the pictures. */
    protected open val data: StoreSamples get() = StoreSampleData

    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val dir: File? = System.getProperty("storeScreenshotDir")?.let(::File)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    /**
     * Draws [content] into $name.png. [prepare] runs once it is on screen (to scroll, or to
     * play a few moves). [width] and [height] are the picture's size in pixels.
     */
    protected fun shoot(
        name: String,
        tab: Int? = null,
        prepare: () -> Unit = {},
        dark: Boolean = false,
        width: Int = 1080,
        height: Int = 1920,
        content: @Composable () -> Unit,
    ) {
        assumeTrue(dir != null)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = dark) {
                if (tab == null) FadedEdge(content) else WithTabBar(tab) { FadedEdge(content) }
            }
        }
        compose.waitForIdle()
        prepare()
        compose.waitForIdle()
        // Draw the window ourselves: captureToImage waits for a frame that Robolectric never sends.
        val view = compose.activity.window.decorView
        val bitmap = render(view)
        assertEquals("width of $name", width, bitmap.width)
        assertEquals("height of $name", height, bitmap.height)
        dir!!.mkdirs()
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun render(view: View): Bitmap {
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        return bitmap
    }

    /** Fades the bottom of a long screen into the background, so nothing looks cut off mid-line. */
    @Composable
    private fun FadedEdge(content: @Composable () -> Unit) {
        Box(Modifier.fillMaxSize()) {
            content()
            val background = Burnout.colors.background
            Box(
                Modifier
                    .align(Alignment.BottomCenter)
                    .fillMaxWidth()
                    .height(72.dp)
                    .background(Brush.verticalGradient(listOf(background.copy(alpha = 0f), background))),
            )
        }
    }

    /** The app's bottom tab bar, as on the phone, so the pictures look like the real thing. */
    @Composable
    private fun WithTabBar(selected: Int, content: @Composable () -> Unit) {
        // Nurse Burnout Guard's own five colour-coded tabs (docs/NURSE-NAV.md).
        if (AppEdition.isNurse) {
            Scaffold(
                containerColor = Burnout.colors.background,
                contentWindowInsets = WindowInsets(0),
                bottomBar = { NurseTabBar(NURSE_TAB_ROUTES[selected]) {} },
            ) { padding ->
                Box(Modifier.padding(padding).consumeWindowInsets(padding)) { content() }
            }
            return
        }
        val tabs = listOf(
            R.string.tab_today to R.drawable.ic_today,
            R.string.tab_trends to R.drawable.ic_trends,
            R.string.tab_outlook to R.drawable.ic_outlook,
            R.string.tab_library to R.drawable.ic_library,
            R.string.tab_settings to R.drawable.ic_settings,
        )
        Scaffold(
            containerColor = Burnout.colors.background,
            contentWindowInsets = WindowInsets(0),
            bottomBar = {
                NavigationBar(containerColor = Burnout.colors.card) {
                    tabs.forEachIndexed { index, (label, icon) ->
                        NavigationBarItem(
                            selected = index == selected,
                            onClick = {},
                            icon = { Icon(painterResource(icon), contentDescription = null) },
                            label = { Text(stringResource(label), maxLines = 1) },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Burnout.colors.accent,
                                selectedTextColor = Burnout.colors.accent,
                                indicatorColor = Burnout.colors.accent.copy(alpha = 0.15f),
                                unselectedIconColor = Burnout.colors.secondaryText,
                                unselectedTextColor = Burnout.colors.secondaryText,
                            ),
                        )
                    }
                }
            },
        ) { padding ->
            Box(Modifier.padding(padding).consumeWindowInsets(padding)) { content() }
        }
    }

    @Test
    open fun sampleDataGivesTheStatesThePicturesNeed() {
        val review = StoreSampleData.weekReview
        assertEquals(WeekReview.Headline.LIGHTER, review.headline)
        assertEquals(WeekReview.Focus.LUNCH, review.focus)
        assertEquals(7, review.checkIns)
        assertTrue(StoreSampleData.outlook is Outlook.Ready)
        assertTrue(StoreSampleData.lunch is WhatIf.Ready)
    }

    @Test
    open fun today() = shoot("1-today", tab = 0) {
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

    @Test
    open fun outlook() = shoot("2-outlook", tab = 2) {
        OutlookScreen(data.outlook, "Nursing", {}, {}, {})
    }

    @Test
    open fun whatIfLunch() = shoot("3-what-if-lunch") {
        WhatIfScreen(
            kind = WhatIfKind.LUNCH,
            result = data.lunch,
            choice = DayChoice(),
            onCurrentChange = {},
            onTargetChange = { _, _ -> },
            onOpenSource = {},
            onBack = {},
        )
    }

    @Test
    open fun trends() = shoot("4-trends", tab = 1) {
        val data = this.data
        TrendsScreen(data.checkIns, data.today, data.report, data.weekReview)
    }

    @Test
    open fun library() = shoot("5-library", tab = 3) {
        LibraryScreen(onOpenArticle = {}, onOpenSource = {})
    }

    @Test
    open fun weekReview() = shoot("6-week-review") {
        WeekReviewScreen(data.weekReview, onBack = {})
    }
}

/** Mid-morning: the hour the Today screenshots are drawn at (Nurse Burnout Guard's header art follows the hour). */
const val STORE_SCREENSHOT_HOUR = 10

/** What the store screenshots show. Each app has its own. */
interface StoreSamples {
    val today: DayKey
    val checkIns: List<CheckIn>
    val breathingDays: List<DayKey>
    val report: TrendReport
    val nudge: Nudge
    val outlook: Outlook
    val lunch: WhatIf
    val weekReview: WeekReview
}

/**
 * Six weeks of mornings for a nurse on day shifts: tougher mid-week, easier at
 * weekends, a couple of missed mornings, and a lighter week just gone.
 */
object StoreSampleData : StoreSamples {
    /** A Sunday, the day the week in review arrives. */
    override val today = DayKey(2026, 11, 29)

    private data class Day(val sleep: Int, val energy: Int, val mood: Int, val downtime: Boolean, val lunch: Boolean?, val signals: Int = 0)

    /** Monday to Sunday. */
    private val usualWeek = listOf(
        Day(3, 3, 3, downtime = true, lunch = false, signals = 1),
        Day(3, 3, 3, downtime = false, lunch = false, signals = 1),
        Day(3, 3, 4, downtime = true, lunch = true),
        Day(3, 3, 3, downtime = false, lunch = false, signals = 1),
        Day(3, 4, 4, downtime = true, lunch = true),
        Day(4, 4, 4, downtime = true, lunch = null),
        Day(4, 4, 4, downtime = true, lunch = null),
    )

    /** The week just gone (Monday Nov 23 to today): lighter, but still short on lunch breaks. */
    private val lastSevenDays = listOf(
        Day(3, 3, 4, downtime = true, lunch = false),
        Day(3, 3, 3, downtime = false, lunch = false, signals = 1),
        Day(4, 3, 4, downtime = true, lunch = true),
        Day(3, 3, 3, downtime = true, lunch = false),
        Day(4, 4, 4, downtime = true, lunch = true),
        Day(4, 4, 5, downtime = true, lunch = null),
        Day(4, 4, 4, downtime = true, lunch = null),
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
            tookLunchBreak = base.lunch,
        )
    }

    override val breathingDays: List<DayKey> = listOf(1, 3, 4, 8, 12, 15, 22).map { today.adding(-it) }

    override val report = TrendAnalyzer.report(checkIns, today)
    override val nudge = NudgeEngine.nudge(report)
    override val outlook = OutlookEngine.outlook(checkIns, today)
    override val lunch = WhatIfEngine.habit(WhatIfKind.LUNCH, checkIns, today, breathingDays)
    override val weekReview = WeekReview.make(checkIns, breathingDays, today)
}

/** The widget picker's preview, light and dark, for a look and for the pre-Android 12 preview image. */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
open class WidgetPreviewScreenshotTest {
    /** "widget-preview" for Burnout Guard; Nurse Burnout Guard's test uses "widget-preview-nurse". */
    protected open val fileName: String = "widget-preview"

    private fun shoot(variant: String, night: Boolean) {
        val name = "$fileName-$variant"
        // android/store, next to the store screenshots.
        val dir = System.getProperty("widgetPreviewDir")?.let(::File)
        assumeTrue(dir != null)
        val context = androidx.test.core.app.ApplicationProvider.getApplicationContext<android.content.Context>()
        val config = android.content.res.Configuration(context.resources.configuration).apply {
            uiMode = (uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK.inv()) or
                if (night) android.content.res.Configuration.UI_MODE_NIGHT_YES else android.content.res.Configuration.UI_MODE_NIGHT_NO
        }
        val themed = context.createConfigurationContext(config)
        val view = LayoutInflater.from(themed).inflate(R.layout.widget_preview, null)
        val density = themed.resources.displayMetrics.density
        val width = (250 * density).toInt()
        val height = (64 * density).toInt()
        view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY))
        view.layout(0, 0, width, height)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        dir!!.mkdirs()
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    @Config(qualifiers = "xxhdpi")
    fun light() = shoot("light", night = false)

    @Test
    @Config(qualifiers = "xxhdpi")
    fun dark() = shoot("dark", night = true)
}
