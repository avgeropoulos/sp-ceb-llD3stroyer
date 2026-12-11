package com.burnoutguard.app.nurse

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.billing.LifetimeStatus
import com.burnoutguard.app.billing.Plan
import com.burnoutguard.app.billing.PurchaseFacts
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.billing.accessStates
import com.burnoutguard.app.billing.perMonth
import com.burnoutguard.app.billing.playAccess
import com.burnoutguard.app.billing.resolveLifetimeRefresh
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.screens.NursePlanRows
import com.burnoutguard.app.ui.screens.nurseButtonText
import com.burnoutguard.app.R
import com.burnoutguard.core.AccessState
import java.time.Duration
import java.time.Instant
import java.util.Locale
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Shiftbloom's one-time Lifetime purchase: who has access, offline and after a refund, and the paywall's rows. */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(AndroidJUnit4::class)
class NurseLifetimeTest {
    private val start: Instant = Instant.parse("2026-12-11T15:00:00Z")

    private val sub = PurchaseFacts(listOf(SubscriptionManager.PRODUCT_ID), purchased = true, pending = false, acknowledged = true, autoRenewing = true)
    private val lifetime = PurchaseFacts(listOf(SubscriptionManager.LIFETIME_PRODUCT_ID), purchased = true, pending = false, acknowledged = true)

    @Test
    fun lifetimeAloneIsAccess() {
        val access = playAccess(emptyList(), listOf(lifetime))
        assertEquals(LifetimeStatus.OWNED, access.lifetime)
        assertFalse(access.subscriptionActive)
        assertTrue(access.hasAccess)
    }

    @Test
    fun lifetimeWithARenewingSubscriptionIsAccessAndTheSubscriptionStillRenews() {
        val access = playAccess(listOf(sub), listOf(lifetime))
        assertTrue(access.hasAccess)
        assertTrue(access.subscriptionActive)
        // The app says the subscription still renews; it never cancels it.
        assertTrue(access.subscriptionRenews)
        assertFalse(playAccess(listOf(sub.copy(autoRenewing = false)), listOf(lifetime)).subscriptionRenews)
    }

    @Test
    fun aRevokedLifetimeIsNoLongerListedSoThereIsNoAccess() {
        // Google Play stops listing a refunded or revoked one-time purchase.
        val access = playAccess(emptyList(), emptyList())
        assertEquals(LifetimeStatus.NONE, access.lifetime)
        assertFalse(access.hasAccess)
    }

    @Test
    fun aPendingLifetimeGivesNoAccessYet() {
        val pending = lifetime.copy(purchased = false, pending = true, acknowledged = false)
        val access = playAccess(emptyList(), listOf(pending))
        assertEquals(LifetimeStatus.PENDING, access.lifetime)
        assertFalse(access.hasAccess)
    }

    @Test
    fun anUnacknowledgedLifetimeDoesNotCountUntilItIsAcknowledged() {
        assertFalse(playAccess(emptyList(), listOf(lifetime.copy(acknowledged = false))).hasAccess)
        // Another product's purchase never counts.
        assertFalse(playAccess(emptyList(), listOf(lifetime.copy(products = listOf("something_else")))).hasAccess)
    }

    @Test
    fun aLapsedSubscriptionWithLifetimeIsActive() = runTest {
        // Google Play lists no subscription (it lapsed) but Lifetime is owned: yes.
        val access = playAccess(emptyList(), listOf(lifetime))
        val stored = AppSettings(everHadAccess = true, lastAccessWasTrial = false, lastAccessConfirmedAt = start.toEpochMilli(), lifetimeOwned = true)
        val state = accessStates(MutableStateFlow(access.hasAccess), MutableStateFlow(false), MutableStateFlow(stored)) { start }.first()
        assertEquals(AccessState.ACTIVE, state)
    }

    @Test
    fun lifetimeOutlastsTheOfflineRule() = runTest {
        // Offline (Google Play not asked) for a month: a saved Lifetime is still active.
        val confirmed = start.minus(Duration.ofDays(30))
        val stored = AppSettings(everHadAccess = true, lastAccessConfirmedAt = confirmed.toEpochMilli(), lifetimeOwned = true)
        val state = accessStates(MutableStateFlow(null), MutableStateFlow(false), MutableStateFlow(stored)) { start }.first()
        assertEquals(AccessState.ACTIVE, state)
        // Without Lifetime the same facts are past the 72-hour grace.
        val without = accessStates(MutableStateFlow(null), MutableStateFlow(false), MutableStateFlow(stored.copy(lifetimeOwned = false))) { start }.first()
        assertEquals(AccessState.OFFLINE, without)
    }

    @Test
    fun aRefundEndsLifetimeLikeALapse() = runTest {
        val stored = MutableStateFlow(AppSettings(everHadAccess = true, lastAccessConfirmedAt = start.toEpochMilli(), lifetimeOwned = true))
        val entitlement = MutableStateFlow<Boolean?>(null)
        val seen = mutableListOf<AccessState>()
        val job = launch { accessStates(entitlement, MutableStateFlow(false), stored) { start }.toList(seen) }
        runCurrent()
        // Google Play answers: no Lifetime any more, and the saved flag is cleared.
        entitlement.value = false
        stored.value = stored.value.copy(lifetimeOwned = false)
        runCurrent()
        assertEquals(listOf(AccessState.ACTIVE, AccessState.LAPSED), seen)
        // A lapse keeps Your Shiftbloom (with Export and Delete), not a bare paywall.
        assertTrue(com.burnoutguard.app.ui.screens.showsYourShiftbloom(AccessState.LAPSED, hasCheckIns = true))
        job.cancel()
    }

    @Test
    fun refreshWithLifetimeOwnedSavesItAndCountsAsAsked() {
        val r = resolveLifetimeRefresh(emptyList(), inappOk = true, oneTime = listOf(lifetime), storedLifetime = false, noticeShown = false)
        assertEquals(true, r.entitlement)
        assertEquals(true, r.saveLifetime)
        assertTrue(r.asked)
        assertFalse(r.pending)
        // No renewing subscription: no notice.
        assertFalse(r.showNotice)
    }

    @Test
    fun aFailedOneTimeQueryKeepsAStoredLifetimeAsCouldNotAsk() {
        val r = resolveLifetimeRefresh(emptyList(), inappOk = false, oneTime = emptyList(), storedLifetime = true, noticeShown = false)
        assertNull(r.entitlement)
        // The stored flag stays as it is.
        assertNull(r.saveLifetime)
        assertFalse(r.asked)
    }

    @Test
    fun aFailedOneTimeQueryWithNothingStoredKeepsTheSubscriptionAnswer() {
        // Play answered the subscription question (none active): a no, as before Lifetime, so no 72-hour grace.
        val none = resolveLifetimeRefresh(emptyList(), inappOk = false, oneTime = emptyList(), storedLifetime = false, noticeShown = false)
        assertEquals(false, none.entitlement)
        assertNull(none.saveLifetime)
        // Restore says to try again rather than "No Shiftbloom purchase was found".
        assertFalse(none.asked)
        // An active subscription is a yes whatever the one-time query did.
        val subbed = resolveLifetimeRefresh(listOf(sub), inappOk = false, oneTime = emptyList(), storedLifetime = false, noticeShown = false)
        assertEquals(true, subbed.entitlement)
        assertNull(subbed.saveLifetime)
        assertTrue(subbed.asked)
    }

    @Test
    fun aLifetimeThatCouldNotBeAcknowledgedIsNeverANo() {
        val unacked = lifetime.copy(acknowledged = false)
        for (stored in listOf(false, true)) {
            val r = resolveLifetimeRefresh(emptyList(), inappOk = true, oneTime = listOf(unacked), storedLifetime = stored, noticeShown = false)
            assertNull(r.entitlement)
            assertNull(r.saveLifetime)
            assertFalse(r.asked)
        }
    }

    @Test
    fun onlyPlayListingNoLifetimeClearsTheStoredFlag() {
        val r = resolveLifetimeRefresh(emptyList(), inappOk = true, oneTime = emptyList(), storedLifetime = true, noticeShown = false)
        assertEquals(false, r.entitlement)
        assertEquals(false, r.saveLifetime)
        assertTrue(r.asked)
    }

    @Test
    fun aPendingLifetimeIsPendingWithNoAccess() {
        val pending = lifetime.copy(purchased = false, pending = true, acknowledged = false)
        val r = resolveLifetimeRefresh(emptyList(), inappOk = true, oneTime = listOf(pending), storedLifetime = false, noticeShown = false)
        assertEquals(false, r.entitlement)
        assertTrue(r.pending)
        assertTrue(r.asked)
    }

    @Test
    fun theStillRenewsNoticeShowsOnceLifetimeIsOwnedWithARenewingSubscription() {
        // However Lifetime arrived (the listener, a resume after pending, ITEM_ALREADY_OWNED), the refresh raises it.
        val r = resolveLifetimeRefresh(listOf(sub), inappOk = true, oneTime = listOf(lifetime), storedLifetime = true, noticeShown = false)
        assertTrue(r.showNotice)
        // Once dismissed it is not shown again.
        assertFalse(resolveLifetimeRefresh(listOf(sub), inappOk = true, oneTime = listOf(lifetime), storedLifetime = true, noticeShown = true).showNotice)
        // A subscription that will not renew needs no notice.
        assertFalse(resolveLifetimeRefresh(listOf(sub.copy(autoRenewing = false)), inappOk = true, oneTime = listOf(lifetime), storedLifetime = true, noticeShown = false).showNotice)
        // Pending Lifetime: not yet.
        val pending = lifetime.copy(purchased = false, pending = true, acknowledged = false)
        assertFalse(resolveLifetimeRefresh(listOf(sub), inappOk = true, oneTime = listOf(pending), storedLifetime = false, noticeShown = false).showNotice)
    }

    @Test
    fun thePerMonthEquivalentComesFromTheStorePrice() {
        assertEquals("$2.08", perMonth(24_990_000L, "USD", Locale.US))
        assertEquals("$3.33", perMonth(39_990_000L, "USD", Locale.US))
        assertNull(perMonth(24_990_000L, "NOT_A_CURRENCY", Locale.US))
    }

    @Test
    fun rowsOrderDefaultSelectionAndButtonText() {
        val plans = listOf(
            Plan("monthly", "$3.99", null, hasFreeTrial = false, priceAmountMicros = 3_990_000, priceCurrencyCode = "USD"),
            Plan("lifetime", "$39.99", null, hasFreeTrial = false, priceAmountMicros = 39_990_000, priceCurrencyCode = "USD"),
            Plan("yearly", "$24.99", "$2.08", hasFreeTrial = true, priceAmountMicros = 24_990_000, priceCurrencyCode = "USD", freeTrialPeriod = "P14D"),
        )
        val rows = NursePlanRows.of(plans)
        assertEquals(listOf("yearly", "lifetime", "monthly"), rows.order)
        assertEquals("yearly", rows.selected(SubscriptionManager.YEARLY)?.basePlanId)
        assertEquals("lifetime", rows.selected(SubscriptionManager.LIFETIME)?.basePlanId)
        // Before Google Play has Lifetime, its row still shows as loading; after, only if it exists.
        assertEquals(listOf("yearly", "lifetime", "monthly"), NursePlanRows.of(emptyList()).order)
        assertEquals(listOf("yearly", "monthly"), NursePlanRows.of(plans.filter { it.basePlanId != "lifetime" }).order)
        assertEquals("yearly", NursePlanRows.of(plans.filter { it.basePlanId != "lifetime" }).selected(SubscriptionManager.LIFETIME)?.basePlanId)

        assertEquals(R.string.paywall_start_trial_nurse, nurseButtonText(trial = true, lifetime = false))
        assertEquals(R.string.paywall_subscribe, nurseButtonText(trial = false, lifetime = false))
        assertEquals(R.string.paywall_buy_once_nurse, nurseButtonText(trial = false, lifetime = true))
        assertEquals("shiftbloom_lifetime", SubscriptionManager.LIFETIME_PRODUCT_ID)
    }
}
