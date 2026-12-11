package com.burnoutguard.app.nurse

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Scaffold
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.STORE_SCREENSHOT_HOUR
import com.burnoutguard.app.ui.NURSE_TAB_ROUTES
import com.burnoutguard.app.ui.NurseTabBar
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import java.io.File
import java.util.Locale
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Shiftbloom at the largest system font size (200%), for a look by eye: Today, My plan, the
 * snapshot and the check-in, 1080 x 1920 like the store pictures, written to
 * android/store/screenshots/nurse-a11y (next to the nurse store pictures).
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w432dp-h768dp-400dpi")
class NurseLargeTextScreenshotTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val dir: File? = System.getProperty("storeScreenshotDir")?.let { File(File(it).parentFile, "nurse-a11y") }

    private val data = NurseStoreSampleData

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun shoot(name: String, tab: Int? = null, content: @Composable () -> Unit) {
        assumeTrue(dir != null)
        compose.setContent {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = 2f)) {
                BurnoutGuardTheme(darkTheme = false) {
                    if (tab == null) {
                        content()
                    } else {
                        Scaffold(
                            containerColor = Burnout.colors.background,
                            contentWindowInsets = WindowInsets(0),
                            bottomBar = { NurseTabBar(NURSE_TAB_ROUTES[tab]) {} },
                        ) { padding -> Box(Modifier.padding(padding).consumeWindowInsets(padding)) { content() } }
                    }
                }
            }
        }
        repeat(3) { compose.mainClock.advanceTimeByFrame(); compose.waitForIdle() }
        val view = compose.activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        dir!!.mkdirs()
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    fun today() = shoot("1-today-200pct", tab = 0) {
        TodayScreen(
            today = data.today, checkIn = null, nudge = data.nudge, streak = data.report.checkInStreak,
            outlook = data.outlook, errorMessage = null, onDismissError = {}, onStartCheckIn = {},
            onStartBreathing = {}, onScheduleLunch = { true }, onScheduleBreak = { null },
            hour = STORE_SCREENSHOT_HOUR, burnoutMap = BurnoutMapSamples.record, progress = NurseProgressSamples.leafy,
        )
    }

    @Test
    fun myPlan() = shoot("2-my-plan-200pct", tab = 1) {
        MyPlanScreen(
            BurnoutMapSamples.record, today = data.today, onOpenSettings = {}, onStart = {}, onOpenStep = {},
            goodThings = com.burnoutguard.core.GoodThingsRecord(),
        )
    }

    @Test
    fun snapshot() = shoot("3-snapshot-200pct") {
        SnapshotScreen(NurseHookSamples.firstResult, today = data.today, onStartPlan = {}, onNotNow = {})
    }

    @Test
    fun checkIn() = shoot("4-check-in-200pct") {
        CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, onSave = {})
    }
}
