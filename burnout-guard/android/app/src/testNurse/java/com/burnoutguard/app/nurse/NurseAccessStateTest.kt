package com.burnoutguard.app.nurse

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.billing.accessStates
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.widget.WidgetState
import com.burnoutguard.core.AccessState
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.ZonedDateTime
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * docs/SHIFTBLOOM-TRUST.md 0.2: one access state that ends the 72-hour offline grace on time, the
 * trial flag from the offer's own free period, and SB-10's widget with no streak in Simple mode.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(AndroidJUnit4::class)
class NurseAccessStateTest {
    private val start: Instant = Instant.parse("2026-12-11T15:00:00Z")

    @Test
    fun theOfflineGraceEndsOnTimeWithNothingElseChanging() = runTest {
        val now = { start.plusMillis(testScheduler.currentTime) }
        val confirmed = start.minus(Duration.ofHours(71))
        val stored = MutableStateFlow(AppSettings(everHadAccess = true, lastAccessConfirmedAt = confirmed.toEpochMilli()))
        val seen = mutableListOf<AccessState>()
        val job = launch { accessStates(MutableStateFlow(null), MutableStateFlow(false), stored, now).toList(seen) }
        runCurrent()
        assertEquals(listOf(AccessState.ACTIVE), seen)
        advanceTimeBy(Duration.ofMinutes(59).toMillis())
        runCurrent()
        assertEquals(listOf(AccessState.ACTIVE), seen)
        advanceTimeBy(Duration.ofMinutes(2).toMillis())
        runCurrent()
        assertEquals(listOf(AccessState.ACTIVE, AccessState.OFFLINE), seen)
        job.cancel()
    }

    @Test
    fun googlePlayAnsweringDecidesAtOnce() = runTest {
        val entitlement = MutableStateFlow<Boolean?>(null)
        val stored = MutableStateFlow(AppSettings(everHadAccess = true, lastAccessWasTrial = true, lastAccessConfirmedAt = start.toEpochMilli()))
        val seen = mutableListOf<AccessState>()
        val job = launch { accessStates(entitlement, MutableStateFlow(false), stored, { start }).toList(seen) }
        runCurrent()
        entitlement.value = false
        runCurrent()
        assertEquals(listOf(AccessState.ACTIVE, AccessState.TRIAL_ENDED), seen)
        job.cancel()
    }

    @Test
    fun aMonthLongTrialIsStillATrialOnDayEight() {
        val zone = ZoneId.of("America/New_York")
        val bought = ZonedDateTime.of(2026, 12, 1, 20, 0, 0, 0, zone)
        val ends = SubscriptionManager.trialEndsAt(bought.toInstant().toEpochMilli(), "P1M", zone)!!
        assertEquals(bought.plusMonths(1).toInstant().toEpochMilli(), ends)
        val dayEight = bought.plusDays(8).toInstant().toEpochMilli()
        // Not over on day 8 (the old 7-day guess said it was), over once the month is up.
        assertFalse(SubscriptionManager.trialIsOver(lastWasTrial = true, trialEndsAt = ends, purchaseTime = bought.toInstant().toEpochMilli(), now = dayEight))
        assertTrue(SubscriptionManager.trialIsOver(lastWasTrial = true, trialEndsAt = ends, purchaseTime = bought.toInstant().toEpochMilli(), now = ends))
        // A paid purchase is never a trial, and an unreadable period gives no end.
        assertFalse(SubscriptionManager.trialIsOver(lastWasTrial = false, trialEndsAt = null, purchaseTime = 0, now = dayEight))
        assertNull(SubscriptionManager.trialEndsAt(0, "soon"))
        assertEquals(
            bought.plusWeeks(2).toInstant().toEpochMilli(),
            SubscriptionManager.trialEndsAt(bought.toInstant().toEpochMilli(), "P2W", zone),
        )
    }

    @Test
    fun simpleModeDropsTheWidgetStreak() {
        assertEquals(WidgetState.CheckedIn(null), WidgetState.CheckedIn(5).withoutStreak(simpleMode = true))
        assertEquals(WidgetState.CheckedIn(5), WidgetState.CheckedIn(5).withoutStreak(simpleMode = false))
        assertEquals(WidgetState.NotCheckedIn, WidgetState.NotCheckedIn.withoutStreak(simpleMode = true))
    }
}
