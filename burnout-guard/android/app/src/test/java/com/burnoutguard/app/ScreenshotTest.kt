package com.burnoutguard.app

import android.graphics.Bitmap
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import android.graphics.Canvas
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.OutlookScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.app.ui.screens.TrendsScreen
import com.burnoutguard.app.ui.screens.WhatIfScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.OutlookEngine
import com.burnoutguard.core.TrendAnalyzer
import com.burnoutguard.core.WhatIfEngine
import com.burnoutguard.core.WhatIfKind
import java.io.File
import org.junit.Assume.assumeTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Renders key screens, light and dark, and at 200% text, to PNG files in
 * android/screenshots so layouts can be looked at without a phone. These are
 * pictures to look at, not comparisons: they never fail on a pixel change.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "w411dp-h1400dp-xhdpi")
class ScreenshotTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val today = DayKey(2026, 11, 28)

    /** 40 mornings of made-up check-ins with a gentle weekly rhythm. */
    private val checkIns: List<CheckIn> = (39 downTo 0).map { ago ->
        val wave = (ago * 3) % 5
        CheckIn(
            day = today.adding(-ago),
            sleep = 1 + (wave + 2) % 5,
            energy = 1 + (wave + 1) % 5,
            mood = 1 + (ago % 4),
            bodySignals = if (ago % 3 == 0) setOf(BodySignal.TENSION, BodySignal.TIRED_EYES) else emptySet(),
            hadDowntime = ago % 3 != 1,
            tookLunchBreak = if (ago % 4 == 0) null else ago % 2 == 0,
        )
    }

    private val dir: File? = System.getProperty("screenshotDir")?.let(::File)

    private fun shoot(name: String, dark: Boolean = false, fontScale: Float = 1f, content: @Composable () -> Unit) {
        assumeTrue(dir != null)
        compose.setContent {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale)) {
                BurnoutGuardTheme(darkTheme = dark) { content() }
            }
        }
        compose.waitForIdle()
        // Draw the window ourselves: captureToImage waits for a frame that Robolectric never sends.
        val view = compose.activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        dir!!.mkdirs()
        File(dir, "$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Composable
    private fun Today(banner: UpdateBanner = UpdateBanner.None) {
        val report = TrendAnalyzer.report(checkIns, today)
        TodayScreen(
            today = today,
            checkIn = checkIns.last(),
            nudge = NudgeEngine.candidates(report.patterns.first()).first().copy(showsSupport = true),
            streak = report.checkInStreak,
            outlook = OutlookEngine.outlook(checkIns.take(9), today),
            errorMessage = null,
            onDismissError = {},
            onStartCheckIn = {},
            onStartBreathing = {},
            onScheduleLunch = { true },
            updateBanner = banner,
        )
    }

    @Composable
    private fun Outlook() = OutlookScreen(OutlookEngine.outlook(checkIns, today), "Nursing", {}, {}, {})

    @Composable
    private fun WhatIf() = WhatIfScreen(
        kind = WhatIfKind.LUNCH,
        result = WhatIfEngine.habit(WhatIfKind.LUNCH, checkIns, today),
        choice = DayChoice(),
        onCurrentChange = {},
        onTargetChange = { _, _ -> },
        onOpenSource = {},
        onBack = {},
    )

    @Composable
    private fun Paywall() = PaywallScreen(
        plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = true,
        onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
        onDebugBypass = {}, onDismissError = {},
    )

    @Composable
    private fun Settings() = SettingsScreen(
        settings = AppSettings(hasOnboarded = true, reminderEnabled = true, weeklyRecapEnabled = true),
        onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> }, onSetWeeklyRecap = { true },
        onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {}, onRestore = {},
        subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
    )

    @Composable
    private fun CheckInStep5() = CheckInFlowScreen(
        existing = checkIns.last(), canCancel = true, onCancel = {}, onSave = {},
    )

    @Test fun todayLight() = shoot("today-light") { Today() }
    @Test fun todayDark() = shoot("today-dark", dark = true) { Today() }
    @Test fun todayUpdateBanner() = shoot("today-update-banner") { Today(UpdateBanner.PlayAvailable) }
    @Test fun todayUpdateReady() = shoot("today-update-ready-dark", dark = true) { Today(UpdateBanner.ReadyToRestart) }
    @Test fun todayLargeText() = shoot("today-200pct", fontScale = 2f) { Today() }
    @Test fun trendsLight() = shoot("trends-light") { TrendsScreen(checkIns, today, TrendAnalyzer.report(checkIns, today)) }
    @Test fun trendsDark() = shoot("trends-dark", dark = true) { TrendsScreen(checkIns, today, TrendAnalyzer.report(checkIns, today)) }
    @Test fun outlookLight() = shoot("outlook-light") { Outlook() }
    @Test fun outlookDark() = shoot("outlook-dark", dark = true) { Outlook() }
    @Test fun outlookLargeText() = shoot("outlook-200pct", fontScale = 2f) { Outlook() }
    @Test fun whatIfLight() = shoot("whatif-lunch-light") { WhatIf() }
    @Test fun whatIfDark() = shoot("whatif-lunch-dark", dark = true) { WhatIf() }
    @Test fun paywallLight() = shoot("paywall-light") { Paywall() }
    @Test fun paywallDark() = shoot("paywall-dark", dark = true) { Paywall() }
    @Test fun paywallLargeText() = shoot("paywall-200pct", fontScale = 2f) { Paywall() }
    @Test fun settingsLight() = shoot("settings-light") { Settings() }
    @Test fun settingsDark() = shoot("settings-dark", dark = true) { Settings() }
    @Test fun checkInLight() = shoot("checkin-step1-light") { CheckInStep5() }
    @Test fun checkInLargeText() = shoot("checkin-step1-200pct", fontScale = 2f) { CheckInStep5() }
}
