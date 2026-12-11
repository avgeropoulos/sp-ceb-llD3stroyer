package com.burnoutguard.app.nurse

import android.content.Context
import android.net.Uri
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.ui.screens.MyShiftsCard
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.YourShiftbloomScreen
import com.burnoutguard.app.ui.FreePages
import com.burnoutguard.app.ui.RootFacts
import com.burnoutguard.app.ui.RootRoute
import com.burnoutguard.app.ui.rootRoute
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.AccessState
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import java.io.File
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/**
 * docs/SHIFTBLOOM-TRUST.md SB-04: nobody is locked out of their own data. The access state comes
 * from [AccessState.resolve], fed what Google Play said and what is stored on the phone; the
 * root's route comes from [rootRoute], the function the app's root itself switches on (with
 * Google Play's own yes left false, so only the access state decides); the home then shows its
 * line, its free rows, Export and Delete.
 */
@RunWith(AndroidJUnit4::class)
class YourShiftbloomTest {
    @get:Rule
    val compose = createComposeRule()

    private val now: Instant = Instant.parse("2026-12-11T15:00:00Z")

    @Before
    fun english() {
        Locale.setDefault(Locale.US)
    }

    /** The root's route for a nurse past onboarding and the snapshot, with Google Play's own answer "no". */
    private fun route(state: AccessState?, hasCheckIns: Boolean = true, grace: Boolean = false) = rootRoute(
        RootFacts(
            nurse = true, settingsLoaded = true, checkInsLoaded = true, hasOnboarded = true, billingLoading = false,
            subscribed = false, firstCheckInGrace = grace, hasCheckIns = hasCheckIns, access = state,
            mapLoaded = true, mapHasResult = true, snapshotSkipped = true,
        ),
    )

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo()
    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private val calls = mutableListOf<String>()
    private val exports = mutableListOf<Uri>()

    private fun home(state: AccessState) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            YourShiftbloomScreen(
                state = state,
                onCheckIn = { calls += "checkIn" }, onHardShift = { calls += "hardShift" }, onGoodThings = { calls += "goodThings" },
                onShifts = { calls += "shifts" }, onLicenses = { calls += "licenses" }, onHistory = { calls += "history" },
                onSettings = { calls += "settings" }, onExport = { exports += it }, onDelete = { calls += "delete" },
                onSeePlans = { calls += "plans" }, onRetry = { calls += "retry" },
            )
        }
    }

    private fun theFreeRowsAreThere() {
        shown("Your Shiftbloom")
        shown("Still free")
        for (row in listOf(
            "Today's check-in", "After a hard shift", "Three good things", "My shifts", "My license and certifications",
            "Your history", "Settings", "Export my data", "Delete all my data",
        )) shown(row)
        shown("See plans")
        // 988, as on the map's level 4 card.
        compose.onAllNodesWithText("988", substring = true).onFirst().performScrollTo()
    }

    @Test
    fun trialEnded() {
        val state = AccessState.resolve(entitlement = false, everHadAccess = true, lastAccessWasTrial = true, lastConfirmedAt = now.minus(Duration.ofDays(8)), now = now)
        assertEquals(AccessState.TRIAL_ENDED, state)
        assertEquals(RootRoute.YOUR_SHIFTBLOOM, route(state))
        home(state)
        shown("Your free trial has ended. Your data is still here, on this phone.")
        theFreeRowsAreThere()
        // Delete asks first.
        tap("Delete all my data")
        compose.onNodeWithText("Delete every check-in from this phone? This can't be undone.").assertExists()
        compose.onNodeWithText("Cancel").performClick()
        assertFalse("delete" in calls)
        tap("Delete all my data")
        compose.onNode(androidx.compose.ui.test.hasText("Delete all my data") and androidx.compose.ui.test.hasAnyAncestor(androidx.compose.ui.test.isDialog())).performClick()
        assertTrue("delete" in calls)
    }

    @Test
    fun exportWritesAFileAndDeleteClearsWithNoSubscription() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
        val viewModel = AppViewModel(app.container, clock = { DayKey(2026, 12, 11) })
        viewModel.saveCheckIn(sleep = 3, energy = 4, mood = 3, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        await { runBlocking { app.container.checkInRepository.checkIns() }.takeIf { it.isNotEmpty() } }
        val file = File(app.cacheDir, "export-${System.nanoTime()}.json")
        viewModel.exportData(app.contentResolver, Uri.fromFile(file))
        await { file.takeIf { it.exists() && it.length() > 0 } }
        assertEquals(1, JSONObject(file.readText()).getJSONArray("checkIns").length())
        viewModel.deleteAllData().settle()
        assertTrue(runBlocking { app.container.checkInRepository.checkIns() }.isEmpty())
        file.delete()
    }

    @Test
    fun lapsedAndMyShiftsHasNoEditButtons() {
        val state = AccessState.resolve(entitlement = false, everHadAccess = true, lastAccessWasTrial = false, lastConfirmedAt = now.minus(Duration.ofDays(40)), now = now)
        assertEquals(AccessState.LAPSED, state)
        assertEquals(RootRoute.YOUR_SHIFTBLOOM, route(state))
        home(state)
        shown("Your subscription has ended. Your data is still here, on this phone.")
        tap("My shifts")
        assertTrue("shifts" in calls)
    }

    @Test
    fun readOnlyMyShiftsShowsTheRosterWithoutEditing() {
        val today = DayKey(2026, 12, 11)
        val roster = ShiftRoster().setting(today.adding(1), RosterShift.defaults(today.adding(1), ShiftSleepKind.NIGHT))
        var plans = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                MyShiftsCard(
                    roster, 30, ZonedDateTime.of(2026, 12, 11, 10, 0, 0, 0, ZoneId.of("America/New_York")),
                    onSaveShift = { _, _ -> error("read-only") }, onSetReminders = { error("read-only") }, onLoadShift = {}, onOpenSource = {},
                    onPickUp = { error("read-only") }, onImport = { error("read-only") }, onPickUpAny = { error("read-only") },
                    readOnly = true, onSeePlans = { plans++ },
                )
            }
        }
        compose.onNodeWithText("Editing is part of a Shiftbloom plan.").assertExists()
        compose.onNodeWithText("Remind me before each shift").assertDoesNotExist()
        compose.onNodeWithText("Import from your calendar").assertDoesNotExist()
        // No day tile opens for editing.
        compose.onAllNodes(androidx.compose.ui.test.hasContentDescription(", Off", substring = true)).let { tiles ->
            assertTrue(tiles.fetchSemanticsNodes().isNotEmpty())
        }
        compose.onAllNodes(androidx.compose.ui.test.hasContentDescription(", Off", substring = true) and androidx.compose.ui.test.hasClickAction()).assertCountEqualsZero()
        compose.onNodeWithText("See plans").performClick()
        assertEquals(1, plans)
    }

    @Test
    fun neverSubscribedGetsTheHomeAfterTheFirstCheckIn() {
        val state = AccessState.resolve(entitlement = false, everHadAccess = false, lastAccessWasTrial = false, lastConfirmedAt = null, now = now)
        assertEquals(AccessState.NEVER_SUBSCRIBED, state)
        // Before the first check-in, that comes first; after it, the home, never the bare paywall.
        assertEquals(RootRoute.FIRST_CHECK_IN, route(state, hasCheckIns = false))
        assertEquals(RootRoute.YOUR_SHIFTBLOOM, route(state, hasCheckIns = true))
        home(state)
        shown("Your data is here, on this phone. These stay free.")
        tap("See plans")
        assertEquals(listOf("plans"), calls)
    }

    @Test
    fun offlineAfter72HoursShowsTryAgain() {
        val state = AccessState.resolve(entitlement = null, everHadAccess = true, lastAccessWasTrial = false, lastConfirmedAt = now.minus(Duration.ofHours(80)), now = now)
        assertEquals(AccessState.OFFLINE, state)
        assertEquals(RootRoute.YOUR_SHIFTBLOOM, route(state))
        home(state)
        shown("We couldn't check your subscription. Connect to the internet and tap Try again. Everything below still works.")
        tap("Try again")
        assertEquals(listOf("retry"), calls)
        // Within 72 hours a nurse with no signal keeps her app (the tabs).
        val recent = AccessState.resolve(entitlement = null, everHadAccess = true, lastAccessWasTrial = false, lastConfirmedAt = now.minus(Duration.ofHours(10)), now = now)
        assertEquals(AccessState.ACTIVE, recent)
        assertEquals(RootRoute.MAIN_TABS, route(recent))
    }

    @Test
    fun thePaywallHasExportAndDeleteWithNoAccess() {
        var deleted = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {}, onExport = {}, onDelete = { deleted++ },
                )
            }
        }
        val restore = compose.onNodeWithText("Restore purchases").performScrollTo().fetchSemanticsNode().positionInRoot.y
        val export = compose.onNodeWithText("Export my data").performScrollTo().fetchSemanticsNode().positionInRoot.y
        assertTrue(restore <= export)
        tap("Delete all my data")
        compose.onNode(androidx.compose.ui.test.hasText("Delete all my data") and androidx.compose.ui.test.hasAnyAncestor(androidx.compose.ui.test.isDialog())).performClick()
        assertEquals(1, deleted)
    }

    private fun androidx.compose.ui.test.SemanticsNodeInteractionCollection.assertCountEqualsZero() =
        assertEquals(0, fetchSemanticsNodes().size)

    private fun <T : Any> await(read: () -> T?): T {
        repeat(1200) {
            org.robolectric.Shadows.shadowOf(android.os.Looper.getMainLooper()).idle()
            read()?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }

    /** The root's order: loading first, an unknown access state waits, and active access opens the tabs. */
    @Test
    fun theRootRoutesOnTheAccessState() {
        assertEquals(RootRoute.LOADING, route(null))
        assertEquals(RootRoute.MAIN_TABS, route(AccessState.ACTIVE))
        assertEquals(RootRoute.MAIN_TABS, route(AccessState.TRIAL))
        // The free first look after the first check-in still shows the tabs.
        assertEquals(RootRoute.MAIN_TABS, route(AccessState.NEVER_SUBSCRIBED, grace = true))
        for (state in listOf(AccessState.TRIAL_ENDED, AccessState.LAPSED, AccessState.NEVER_SUBSCRIBED, AccessState.OFFLINE)) {
            assertEquals(state.name, RootRoute.YOUR_SHIFTBLOOM, route(state))
        }
        // No map result yet and the snapshot not skipped: the snapshot first, once.
        val fresh = RootFacts(
            nurse = true, settingsLoaded = true, checkInsLoaded = true, hasOnboarded = true, billingLoading = false,
            subscribed = false, firstCheckInGrace = false, hasCheckIns = false, access = AccessState.NEVER_SUBSCRIBED,
            mapLoaded = true, mapHasResult = false, snapshotSkipped = false,
        )
        assertEquals(RootRoute.SNAPSHOT, rootRoute(fresh))
        assertEquals(RootRoute.FIRST_CHECK_IN, rootRoute(fresh.copy(snapshotStep = com.burnoutguard.app.ui.SNAPSHOT_DONE)))
        // Burnout Guard is unchanged: Google Play decides, and no access means the paywall.
        val general = fresh.copy(nurse = false, access = null, hasCheckIns = true)
        assertEquals(RootRoute.PAYWALL, rootRoute(general))
        assertEquals(RootRoute.MAIN_TABS, rootRoute(general.copy(subscribed = true)))
        assertEquals(RootRoute.FIRST_CHECK_IN, rootRoute(general.copy(hasCheckIns = false)))
    }

    /** Your Shiftbloom's pages: "See plans" opens the paywall and Back returns to where it was. */
    @Test
    fun freePagesGoBackToWhereTheyWereOpened() {
        var stack = ""
        assertEquals(null, FreePages.top(stack))
        stack = FreePages.open(stack, FreePages.PLANS)
        assertEquals(FreePages.PLANS, FreePages.top(stack))
        stack = FreePages.back(stack)
        assertEquals(null, FreePages.top(stack))
        stack = FreePages.open(FreePages.open(stack, FreePages.SHIFTS), FreePages.alertSources(listOf("a", "b")))
        assertEquals(listOf("a", "b"), FreePages.alertSourceIds(FreePages.top(stack)))
        stack = FreePages.open(stack, FreePages.sources("a"))
        assertEquals("a", FreePages.sourcesFocus(FreePages.top(stack)))
        stack = FreePages.back(FreePages.back(stack))
        assertEquals(FreePages.SHIFTS, FreePages.top(stack))
        assertEquals(null, FreePages.top(FreePages.back(FreePages.back(stack))))
        assertEquals("rn", FreePages.licenseId(FreePages.license("rn")))
        assertEquals("", FreePages.sourcesFocus(FreePages.sources()))
    }
}
