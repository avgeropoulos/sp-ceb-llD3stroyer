package com.burnoutguard.app.nurse

import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.unit.Density
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.billing.Plan
import com.burnoutguard.app.billing.ProductsState
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.ShiftbloomFree
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** docs/SHIFTBLOOM-TRUST.md SB-08: a shorter paywall whose prices and dates come from Google Play only. */
@RunWith(AndroidJUnit4::class)
class NursePaywallTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 12, 11)

    private val plans = listOf(
        Plan("yearly", "$49.99", "$4.17", hasFreeTrial = true, priceAmountMicros = 49_990_000, priceCurrencyCode = "USD", freeTrialPeriod = "P7D"),
        Plan("monthly", "$5.99", null, hasFreeTrial = false, priceAmountMicros = 5_990_000, priceCurrencyCode = "USD"),
    )

    @Before
    fun english() {
        Locale.setDefault(Locale.US)
    }

    private var reloads = 0

    private fun paywall(
        plans: List<Plan>,
        state: ProductsState = if (plans.isEmpty()) ProductsState.LOADING else ProductsState.LOADED,
        record: NurseMapRecord = NurseMapRecord(),
        fontScale: Float = 1f,
    ) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = fontScale)) {
                PaywallScreen(
                    plans = plans, isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = { reloads++ }, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {}, nurseMap = record, today = today, productsState = state,
                    onExport = {}, onDelete = {},
                )
            }
        }
    }

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo().assertIsDisplayed()

    private fun allTexts(): List<String> = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text), useUnmergedTree = true)
        .fetchSemanticsNodes().flatMap { n -> n.config[SemanticsProperties.Text].map { it.text } }

    @Test
    fun bothPricesTheTrialDatesAndGooglePlayTerms() {
        paywall(plans)
        shown("Try Shiftbloom free for 7 days")
        shown("Your answers never leave this phone. No account. Your employer can't see them.")
        shown("$49.99")
        shown("$5.99")
        // Today plus the offer's 7 days, and the reminder 2 days before.
        shown("Today: full access, free.")
        shown("Dec 16: we remind you the trial is ending.")
        shown("Dec 18: your subscription starts at $49.99 a year unless you cancel before then.")
        shown(
            "Free until Dec 18. Then $49.99 a year, renewing until you cancel in Google Play. " +
                "Cancel at least a day before Dec 18 and you won't be charged.",
        )
        assertTrue(allTexts().none { it.contains("cancelled", ignoreCase = true) || it.contains("canceled", ignoreCase = true) })
        shown(ShiftbloomFree.ALWAYS_FREE_LINE)
        assertEquals(1, compose.onAllNodesWithText(ShiftbloomFree.ALWAYS_FREE_LINE).fetchSemanticsNodes().size)
        // The four benefits only.
        for (b in listOf("Sleep planned around every shift", "Should I pick up this shift? Hours and pay", "License and CE reminders", "Your 12-week plan, a minute at a time")) shown(b)
        compose.onNodeWithText("Physician-written articles on stress and recovery").assertDoesNotExist()
    }

    @Test
    fun aPlanWithNoFreePhaseHasNoTrialWording() {
        paywall(plans)
        compose.onNodeWithText("Monthly").performScrollTo().performClick()
        shown("$5.99 a month, renewing until you cancel in Google Play.")
        compose.onNodeWithText("Free until", substring = true).assertDoesNotExist()
        compose.onNodeWithText("Today: full access, free.").assertDoesNotExist()
    }

    @Test
    fun beforePricesLoadNothingCostsAnything() {
        paywall(emptyList())
        assertEquals(2, compose.onAllNodesWithText("Loading prices...").fetchSemanticsNodes().size)
        assertTrue(allTexts().none { "$" in it })
        compose.onNode(hasClickAction() and hasText("Subscribe")).assertIsNotEnabled()
    }

    @Test
    fun aLoadErrorSaysSoWithTryAgainExportAndDelete() {
        paywall(emptyList(), ProductsState.FAILED)
        shown("Prices couldn't be loaded. Check your connection and try again.")
        compose.onNodeWithText("Try again").performScrollTo().performClick()
        assertEquals(1, reloads)
        shown("Export my data")
        shown("Delete all my data")
        assertTrue(allTexts().none { "$" in it })
    }

    @Test
    fun at200PercentThePricesShowWithoutScrolling() {
        paywall(plans, record = BurnoutMapSamples.demo, fontScale = 2f)
        // No scrolling: both prices are on the first screen.
        compose.onNodeWithText("$49.99").assertIsDisplayed()
        compose.onNodeWithText("$5.99").assertIsDisplayed()
    }

    @Test
    fun theTrialEndMatchesAThreeDayOffer() {
        paywall(listOf(plans[0].copy(freeTrialPeriod = "P3D")))
        shown("Try Shiftbloom free for 3 days")
        shown("Dec 14: your subscription starts at $49.99 a year unless you cancel before then.")
    }
}
