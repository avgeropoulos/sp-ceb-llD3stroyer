package com.burnoutguard.app

import android.content.Context
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.SourcesScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.ContentConfig
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Edition
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.WorkChange
import java.util.Locale
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Burnout Guard (the "general" flavor) is the app it always was. */
@RunWith(AndroidJUnit4::class)
class GeneralEditionTest {
    @get:Rule
    val compose = createComposeRule()

    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Test
    fun startsAsBurnoutGuardWithTheGeneralContent() {
        context // starts the Application
        assertEquals(Edition.GENERAL, BuildConfig.EDITION)
        assertEquals(Edition.GENERAL, Edition.current)
        assertEquals("com.burnoutguard.app", BuildConfig.APPLICATION_ID)
        assertEquals("general", ContentLibrary.current.edition)
        assertEquals("https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/v1/content.json", ContentConfig.URL)
        assertEquals("Burnout Guard", context.getString(R.string.app_name))
        assertEquals("Burnout Guard", AppEdition.name)
        assertEquals("Burnout Guard feedback", Feedback.SUBJECT)
        assertTrue(BuildConfig.TEST_UPDATES_URL.endsWith("/releases/download/burnout-guard-android-test/update.json"))
    }

    @Test
    fun noFieldIsPickedUntilTheUserPicksOne() = runTest {
        val app = context as BurnoutGuardApplication
        assertEquals("", app.container.settingsRepository.current().professionalField)
    }

    @Test
    fun sourcesSayWhenTheyWereLastCheckedAndWhereEachWasRead() {
        Locale.setDefault(Locale.US)
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { SourcesScreen(focusId = null, onBack = {}) } }
        compose.onNodeWithText(
            "Every number in this app comes from a published source that was read and checked. Last checked December 7, 2026.",
        ).assertExists()
        val first = EvidenceLibrary.all.first()
        compose.onNodeWithText("Read in: ${first.source}.").performScrollTo().assertExists()
    }

    @Test
    fun todayHasNoUnwindCard() {
        Locale.setDefault(Locale.US)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = DayKey(2026, 11, 29), checkIn = null, nudge = null, streak = 3,
                    outlook = Outlook.NeedMoreData(3, 14, 11), errorMessage = null, onDismissError = {},
                    onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                )
            }
        }
        compose.onNodeWithText("Good morning").assertExists()
        compose.onNodeWithText("Unwind for a minute").assertDoesNotExist()
        compose.onNodeWithText("Bubble pop").assertDoesNotExist()
        compose.onNodeWithText("Calm match").assertDoesNotExist()
        compose.onNodeWithText("Breathing garden").assertDoesNotExist()
        // Nor the burnout map (docs/NURSE-MAP.md is Shiftbloom only).
        compose.onNodeWithText("Where am I on the burnout map?").assertDoesNotExist()
        compose.onNodeWithText("Where you could be").assertDoesNotExist()
        // Nor "What helps" (docs/NURSE-MAP.md §10).
        compose.onNodeWithText("What helps you most").assertDoesNotExist()
        compose.onNodeWithText("See what helps").assertDoesNotExist()
    }

    @Test
    fun libraryHasNoWhatHelpsRow() {
        Locale.setDefault(Locale.US)
        // As the app wires it in Burnout Guard: no nurse section at all.
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { LibraryScreen(onOpenArticle = {}, onOpenSource = {}) } }
        compose.onNodeWithText("What helps: ranked for you").assertDoesNotExist()
        compose.onNodeWithText("What the research shows").assertDoesNotExist()
        compose.onNodeWithText("Points lower on your burnout score", substring = true).assertDoesNotExist()
    }

    @Test
    fun theProjectionPlanIsNotKeptOrExported() {
        val app = context as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container)
        viewModel.saveNurseMapPlan(NurseMapPlan(5, listOf(WorkChange.BREAKS)))
        org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle()
        assertTrue(viewModel.nurseMap.value.isEmpty)
        val export = kotlinx.coroutines.runBlocking { app.container.checkInRepository.exportJson() }
        assertTrue(!export.contains("nurseMap") && !export.contains("workChanges"))
    }

    @Test
    fun trendsHaveNoBurnoutMapRow() {
        Locale.setDefault(Locale.US)
        val day = DayKey(2026, 11, 29)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                com.burnoutguard.app.ui.screens.TrendsScreen(emptyList(), day, com.burnoutguard.core.TrendAnalyzer.report(emptyList(), day))
            }
        }
        compose.onNodeWithText("Burnout map").assertDoesNotExist()
    }

    @Test
    fun paywallKeepsBurnoutGuardPricesAndNote() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {},
                )
            }
        }
        compose.onNodeWithText("$99.00").performScrollTo().assertExists()
        compose.onNodeWithText("$9.99").performScrollTo().assertExists()
        compose.onNodeWithText("About two months free").performScrollTo().assertExists()
        compose.onNodeWithText("$8.25 a month, billed yearly").performScrollTo().assertExists()
        compose.onNodeWithText("Save", substring = true).assertDoesNotExist()
    }

    /** Shiftbloom's Lifetime purchase is not part of Burnout Guard: no row, no "Buy once", even if a plan were given. */
    @Test
    fun paywallHasNoLifetimeRow() {
        Locale.setDefault(Locale.US)
        val plans = listOf(
            com.burnoutguard.app.billing.Plan("yearly", "$99.00", "$8.25", hasFreeTrial = true, priceAmountMicros = 99_000_000, priceCurrencyCode = "USD"),
            com.burnoutguard.app.billing.Plan("monthly", "$9.99", null, hasFreeTrial = true, priceAmountMicros = 9_990_000, priceCurrencyCode = "USD"),
            com.burnoutguard.app.billing.Plan("lifetime", "$39.99", null, hasFreeTrial = false, priceAmountMicros = 39_990_000, priceCurrencyCode = "USD"),
        )
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = plans, isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {},
                )
            }
        }
        compose.onNodeWithText("$99.00").performScrollTo().assertExists()
        for (gone in listOf("Lifetime", "$39.99", "Pay once", "Buy once", "Best value")) {
            compose.onNodeWithText(gone, substring = true).assertDoesNotExist()
        }
        assertEquals("burnout_guard_premium", com.burnoutguard.app.billing.SubscriptionManager.PRODUCT_ID)
    }

    /** docs/SHIFTBLOOM-TRUST.md SB-03: Burnout Guard keeps its insights setting. */
    @Test
    fun settingsStillShowTheInsightsSwitch() {
        Locale.setDefault(Locale.US)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                com.burnoutguard.app.ui.screens.SettingsScreen(
                    settings = com.burnoutguard.app.data.AppSettings(hasOnboarded = true),
                    onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> }, onSetWeeklyRecap = { true },
                    onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {}, onRestore = {},
                    subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
                )
            }
        }
        compose.onNodeWithText("Share anonymous insights").performScrollTo().assertExists()
        compose.onNodeWithText("What would be shared").performScrollTo().assertExists()
        compose.onNodeWithText("A note on Sundays at 18:00 to look back at your week in Trends.").performScrollTo().assertExists()
        compose.onNodeWithText("Simple mode").assertDoesNotExist()
        compose.onNodeWithText("Time off").assertDoesNotExist()
    }

    /** SB-06a: the general app keeps its time-of-day greeting; Shiftbloom's paywall and home are not here. */
    @Test
    fun theGreetingStillFollowsTheTimeOfDay() {
        assertEquals(R.string.header_good_morning, com.burnoutguard.app.ui.screens.greeting(7))
        assertEquals("Good morning", context.getString(com.burnoutguard.app.ui.screens.greeting(7)))
        assertEquals("Good morning", context.getString(R.string.widget_good_morning))
    }
}
