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

    /** The new prices: $24.99 a year with a 14-day trial, $39.99 once, $3.99 a month. */
    private val withLifetime = listOf(
        Plan("yearly", "$24.99", "$2.08", hasFreeTrial = true, priceAmountMicros = 24_990_000, priceCurrencyCode = "USD", freeTrialPeriod = "P14D"),
        Plan("monthly", "$3.99", null, hasFreeTrial = false, priceAmountMicros = 3_990_000, priceCurrencyCode = "USD"),
        Plan("lifetime", "$39.99", null, hasFreeTrial = false, priceAmountMicros = 39_990_000, priceCurrencyCode = "USD"),
    )

    private val bought = mutableListOf<String>()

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
        pending: Boolean = false,
    ) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            val density = LocalDensity.current
            CompositionLocalProvider(LocalDensity provides Density(density.density, fontScale = fontScale)) {
                PaywallScreen(
                    plans = plans, isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = { bought += it }, onReload = { reloads++ }, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {}, nurseMap = record, today = today, productsState = state,
                    onExport = {}, onDelete = {}, purchasePending = pending,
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
        // Yearly, Lifetime and Monthly all wait for Google Play.
        assertEquals(3, compose.onAllNodesWithText("Loading prices...").fetchSemanticsNodes().size)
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
    fun at200PercentAllThreePlansFitAndWork() {
        paywall(withLifetime, record = BurnoutMapSamples.demo, fontScale = 2f)
        compose.onNodeWithText("$24.99").assertIsDisplayed()
        compose.onNodeWithText("$39.99").assertIsDisplayed()
        compose.onNodeWithText("$3.99").performScrollTo().assertIsDisplayed()
        compose.onNodeWithText("Lifetime").performScrollTo().performClick()
        compose.onNode(hasClickAction() and hasText("Buy once")).performScrollTo().performClick()
        assertEquals(listOf("lifetime"), bought)
    }

    private fun top(text: String): Float = compose.onNodeWithText(text).fetchSemanticsNode().boundsInRoot.top

    @Test
    fun threeRowsYearlyLifetimeMonthlyWithYearlySelected() {
        paywall(withLifetime)
        // Monthly sits below the first screen: scroll it in, then compare where the rows are.
        compose.onNodeWithText("Monthly").performScrollTo()
        assertTrue(top("Yearly") < top("Lifetime"))
        assertTrue(top("Lifetime") < top("Monthly"))
        shown("Best value")
        shown("Pay once")
        shown("One payment. No subscription, nothing renews.")
        // The per-month line from Google Play's price, and the trial from the offer (14 days, not 7).
        shown("about $2.08 a month")
        shown("14-day free trial")
        shown("Try Shiftbloom free for 14 days")
        compose.onNode(hasClickAction() and hasText("Start free trial")).performScrollTo().performClick()
        assertEquals(listOf("yearly"), bought)
        assertTrue(allTexts().none { it.contains("7 days") || it.contains("7-day") })
    }

    @Test
    fun theButtonAndTermsFollowTheSelection() {
        paywall(withLifetime)
        shown("Free until Dec 25. Then $24.99 a year, renewing until you cancel in Google Play. Cancel at least a day before Dec 25 and you won't be charged.")

        compose.onNodeWithText("Lifetime").performScrollTo().performClick()
        compose.onNode(hasClickAction() and hasText("Buy once")).performScrollTo().assertIsDisplayed()
        shown("One-time purchase of $39.99. No subscription, nothing renews. Restore it any time on this Google account.")
        compose.onNodeWithText("Free until", substring = true).assertDoesNotExist()
        compose.onNodeWithText("Today: full access, free.").assertDoesNotExist()
        compose.onNodeWithText("Start free trial").assertDoesNotExist()

        compose.onNodeWithText("Monthly").performScrollTo().performClick()
        compose.onNode(hasClickAction() and hasText("Subscribe")).performScrollTo().performClick()
        shown("$3.99 a month, renewing until you cancel in Google Play.")
        assertEquals(listOf("monthly"), bought)

        // The always-free list and the links stay whatever is selected.
        shown(ShiftbloomFree.ALWAYS_FREE_LINE)
        shown("Restore purchases")
        shown("Terms")
        shown("Privacy")
    }

    @Test
    fun yearlyWithoutATrialSaysSubscribe() {
        paywall(withLifetime.map { if (it.basePlanId == "yearly") it.copy(hasFreeTrial = false, freeTrialPeriod = null) else it })
        compose.onNode(hasClickAction() and hasText("Subscribe")).performScrollTo().assertIsDisplayed()
        shown("$24.99 a year, renewing until you cancel in Google Play.")
        compose.onNodeWithText("free trial", substring = true).assertDoesNotExist()
    }

    @Test
    fun noLifetimeRowWhenGooglePlayHasNone() {
        paywall(plans)
        compose.onNodeWithText("Lifetime").assertDoesNotExist()
        compose.onNodeWithText("Pay once").assertDoesNotExist()
    }

    @Test
    fun aPendingPurchaseSaysSo() {
        paywall(withLifetime, pending = true)
        shown("Your purchase is pending. You'll get access once it's approved.")
    }

    @Test
    fun buyingLifetimeOverASubscriptionPointsToGooglePlay() {
        var managed = 0
        var dismissed = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                com.burnoutguard.app.ui.screens.LifetimeOverSubscriptionDialog(onManage = { managed++ }, onDismiss = { dismissed++ })
            }
        }
        compose.onNodeWithText("You now have Shiftbloom for life. Your subscription will still renew until you cancel it.").assertIsDisplayed()
        compose.onNodeWithText("Manage subscription").performClick()
        compose.onNodeWithText("OK").performClick()
        assertEquals(1, managed)
        assertEquals(1, dismissed)
    }

    @Test
    fun theTrialEndMatchesAThreeDayOffer() {
        paywall(listOf(plans[0].copy(freeTrialPeriod = "P3D")))
        shown("Try Shiftbloom free for 3 days")
        shown("Dec 14: your subscription starts at $49.99 a year unless you cancel before then.")
    }
}
