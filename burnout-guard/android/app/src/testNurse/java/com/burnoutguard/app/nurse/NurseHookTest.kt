package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.content.Context
import android.os.Looper
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.ExistingWorkPolicy
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.PlannerReminder
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.timeOf
import com.burnoutguard.app.reminders.PlannerReminderResult
import com.burnoutguard.app.ui.screens.LibraryScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.ShiftSleepScreen
import com.burnoutguard.app.ui.screens.SnapshotIntroScreen
import com.burnoutguard.app.ui.screens.SnapshotScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.defaultShiftSleep
import com.burnoutguard.app.ui.screens.planProjection
import com.burnoutguard.app.ui.screens.rolledForward
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftType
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
import org.robolectric.Shadows.shadowOf

/** The free snapshot, the personal paywall and the shift sleep planner (docs/NURSE-HOOK.md). */
@RunWith(AndroidJUnit4::class)
class NurseHookTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 12, 5)
    private val zone = ZoneId.of("America/New_York")

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo().assertIsDisplayed()
    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private fun record(percentile: Double, plan: NurseMapPlan? = null): NurseMapRecord {
        val latest = BurnoutMapSamples.record.latest!!
        return NurseMapRecord().adding(BurnoutMapSamples.profile, latest.copy(date = today, percentile = percentile)).copy(plan = plan)
    }

    @Test
    fun theIntroOffersStartAndSkip() {
        var started = 0
        var skipped = 0
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { SnapshotIntroScreen(onStart = { started++ }, onSkip = { skipped++ }) } }
        shown("See where you stand")
        tap("Start")
        tap("Skip for now")
        assertEquals(1, started)
        assertEquals(1, skipped)
    }

    @Test
    fun theSnapshotShowsWhereYouStandAndWhereYouCouldBe() {
        val r = record(percentile = 96.0)
        var plan = 0
        var notNow = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { SnapshotScreen(r, today, onStartPlan = { plan++ }, onNotNow = { notNow++ }) }
        }
        shown("Your burnout snapshot")
        shown(r.latest!!.level.wording)
        shown("Your work load is heavier than 96 of 100 US nurses.")
        shown("Among US women nurses aged 30 to 39, 59% felt burned out a few times a week or more in 2021 (men the same age: 56%).")
        shown("A national survey figure, not a prediction about you.")
        // SB-02: the standard plan (3 days a week), the trials' range and the plan's own band.
        val p = NurseMapProjections.project(r.profile!!, r.latest!!.cbiScore, 3, emptyList())
        val s = NurseMapProjections.summary(p).plan
        shown("Your score: ${NurseMap.rounded(r.latest!!.cbiScore)} (Full check, Dec 5).")
        shown("In trials of similar programs, scores went down by about 3 to 28 points on average. Your plan line is an estimate, not a prediction for you.")
        shown("Your plan: practicing 3 days a week.")
        shown("Your plan line by week 12: between ${s.endLow} and ${s.endHigh}.")
        compose.onNodeWithText("Practicing 5 days a week", substring = true).assertDoesNotExist()
        shown("What helps most for you")
        // "Start my 12-week plan" stays on screen, pinned under the page (docs/SHIFTBLOOM-FIRST-WEEK.md D.15).
        compose.onNodeWithText("Start my 12-week plan").assertIsDisplayed().performClick()
        compose.onNodeWithText("Not now").assertIsDisplayed().performClick()
        assertEquals(1, plan)
        assertEquals(1, notNow)
    }

    @Test
    fun aLightWorkPatternSaysLighter() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) { SnapshotScreen(record(percentile = 30.4), today, onStartPlan = {}, onNotNow = {}) }
        }
        shown("Your work load is lighter than 70 of 100 US nurses.")
    }

    @Test
    fun afterAHardShiftIsReachableFromThePaywall() {
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {}, today = today, onAfterHardShift = { opened++ },
                )
            }
        }
        tap("Had a hard shift? Take a moment (free)")
        assertEquals(1, opened)
    }

    private fun paywall(r: NurseMapRecord) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            PaywallScreen(
                plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                onDebugBypass = {}, onDismissError = {}, nurseMap = r, today = today,
            )
        }
    }

    @Test
    fun thePaywallIsPersonalOnceThereIsAMapResult() {
        val r = record(percentile = 96.0)
        paywall(r)
        shown("Your 12-week plan is ready")
        shown("Your answers never leave this phone. No account. Your employer can't see them.")
        shown("In trials of similar programs, scores went down by about 3 to 28 points on average. Your plan line is an estimate, not a prediction for you.")
        // SB-08: four benefits, then the always-free line.
        val order = listOf(
            "Sleep planned around every shift",
            "Should I pick up this shift? Hours and pay",
            "License and CE reminders",
            "Your 12-week plan, a minute at a time",
            com.burnoutguard.core.ShiftbloomFree.ALWAYS_FREE_LINE,
        ).map { text -> compose.onNodeWithText(text).performScrollTo().fetchSemanticsNode().positionInRoot.y }
        assertEquals(order.sorted(), order)
        compose.onNodeWithText("Physician-written articles on stress and recovery").assertDoesNotExist()
        compose.onNodeWithText("Care points, streaks and a plant that grows as you look after yourself").assertDoesNotExist()
    }

    /** SB-02: no plan saved means the standard plan, the same one Where you could be uses. */
    @Test
    fun thePaywallAndWhereYouCouldBeProjectTheSamePlan() {
        val r = record(percentile = 96.0)
        val paywallPlan = r.planProjection()!!
        val whereYouCouldBe = NurseMapProjections.project(r.profile!!, r.latest!!.cbiScore, r.planOrDefault)
        assertEquals(whereYouCouldBe, paywallPlan)
        assertEquals(NurseMapPlan.STANDARD, r.planOrDefault)
        // A saved plan of 5 days: both use 5.
        val five = r.copy(plan = NurseMapPlan(5))
        assertEquals(5, five.planOrDefault.daysPerWeek)
        assertEquals(NurseMapProjections.project(r.profile!!, r.latest!!.cbiScore, 5, emptyList()), five.planProjection())
    }

    @Test
    fun aOneDayPlanSaysOneDay() {
        paywall(record(percentile = 96.0, plan = NurseMapPlan(1)))
        shown("Your plan: practicing 1 day a week.")
    }

    @Test
    fun withoutAMapResultThePaywallKeepsItsHeaderAndTheFourBenefits() {
        paywall(NurseMapRecord())
        // Before the store answers there is no trial to name, so the title makes no promise.
        shown("Subscribe to Shiftbloom")
        compose.onNodeWithText("Your 12-week plan is ready").assertDoesNotExist()
        val sleep = compose.onNodeWithText("Sleep planned around every shift").performScrollTo().fetchSemanticsNode().positionInRoot.y
        val license = compose.onNodeWithText("License and CE reminders").fetchSemanticsNode().positionInRoot.y
        assertTrue(sleep < license)
    }

    @Test
    fun todaysSleepPlanTileOpensTheSleepTab() {
        var opened = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    onOpenSleep = { opened++ },
                )
            }
        }
        // The planner's own card left Today for the Sleep tab (docs/NURSE-NAV.md §2).
        compose.onNodeWithText("Plan sleep around your next shift").assertDoesNotExist()
        tap("Sleep plan")
        assertEquals(1, opened)
    }

    @Test
    fun theLibraryHasThePlannerUnderShifts() {
        var opened = 0
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { LibraryScreen(onOpenArticle = {}, onOpenSource = {}, onOpenShiftSleep = { opened++ }) } }
        tap("Plan sleep around your next shift")
        assertEquals(1, opened)
    }

    @Test
    fun defaultsFollowTheLastShiftAndTheNextStart() {
        val morning = ZonedDateTime.of(2026, 12, 5, 9, 0, 0, 0, zone)
        val night = defaultShiftSleep(ShiftType.NIGHT, morning)
        assertEquals(ShiftSleepKind.NIGHT, night.kind)
        assertEquals(today, night.startDay)
        assertEquals(19 * 60, night.start)
        assertEquals(7 * 60, night.end)
        assertEquals(30, night.commute)
        // Day shift by default, and 07:00 has passed, so tomorrow.
        val day = defaultShiftSleep(ShiftType.OFF, morning)
        assertEquals(ShiftSleepKind.DAY, day.kind)
        assertEquals(today.adding(1), day.startDay)
        // A shift that has ended moves to the next time round, reminders off.
        val old = ShiftSleepSettings(ShiftSleepKind.EVENING, today.adding(-3), 15 * 60, 23 * 60, 20, caffeineReminder = true)
        val rolled = old.rolledForward(morning)
        assertEquals(today, rolled.startDay)
        assertFalse(rolled.caffeineReminder)
        assertEquals(20, rolled.commute)
    }

    private val tonight = ShiftSleepSettings(ShiftSleepKind.NIGHT, today, 19 * 60, 7 * 60, 30)
    private val now = ZonedDateTime.of(2026, 12, 5, 10, 0, 0, 0, zone)

    @Test
    fun theNightPlanShowsItsTimelineAndSources() {
        var opened: String? = null
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                ShiftSleepScreen(tonight, null, onChange = { emptyMap() }, onOpenSource = { opened = it }, onBack = {}, now = now)
            }
        }
        shown("Sleep 8:00 AM to 3:00 PM. Last caffeine 2:00 AM.")
        shown("On a break")
        shown("Nap on a break, if your unit allows")
        shown("Too sleepy to drive? Nap first or get a ride")
        shown("Sunglasses on the way home")
        shown("General sleep tips from published research, not medical advice. If you are often too sleepy to function or drive, talk with your doctor.")
        tap("Source: Drake et al., 2013")
        assertEquals("caffeine-six-hours", opened)
    }

    @Test
    fun aTooShortShiftIsRefused() {
        val changes = mutableListOf<ShiftSleepSettings>()
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                ShiftSleepScreen(tonight.copy(start = 9 * 60, end = 12 * 60), null, onChange = { changes += it; emptyMap() }, onOpenSource = {}, onBack = {}, now = now)
            }
        }
        shown("Shifts of 4 to 16 hours only.")
        compose.onNodeWithText("Remind me to wind down").assertDoesNotExist()
        compose.onNodeWithContentDescription("More: Commute").performScrollTo().performClick()
        assertEquals(35, changes.single().commute)
    }

    @Test
    fun aPassedReminderSaysSoAndStaysOff() {
        val app = ApplicationProvider.getApplicationContext<Application>()
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                ShiftSleepScreen(
                    tonight, null,
                    onChange = { s -> if (s.caffeineReminder) mapOf(PlannerReminder.CAFFEINE to PlannerReminderResult.PASSED) else emptyMap() },
                    onOpenSource = {}, onBack = {}, now = now,
                )
            }
        }
        tap("Remind me when to stop caffeine")
        compose.waitForIdle()
        shown("That time has passed.")
        compose.onNodeWithText("Remind me when to stop caffeine").assertIsOff()
    }

    @Test
    fun turnedOffNotificationsAreExplained() {
        // Allowed when asked, but the scheduler still finds notifications off.
        shadowOf(ApplicationProvider.getApplicationContext<Application>()).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                ShiftSleepScreen(
                    tonight, null,
                    onChange = { s -> if (s.windDownReminder) mapOf(PlannerReminder.WIND_DOWN to PlannerReminderResult.NOTIFICATIONS_OFF) else emptyMap() },
                    onOpenSource = {}, onBack = {}, now = now,
                )
            }
        }
        tap("Remind me to wind down")
        compose.waitForIdle()
        shown("Couldn't set a reminder. Notifications may be turned off.")
    }

    /** One test, because the DataStore is a single instance for the whole test run. */
    @Test
    fun thePlannerIsSavedExportedAndDeleted() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        val repo = app.container.shiftSleepRepository
        val tomorrow = tonight.copy(startDay = DayKey(java.time.LocalDate.now()).adding(1), caffeineReminder = true)
        // Other tests' view models may still be finishing a "delete all data" on the shared
        // stores. Run one here first and let it settle, so it can't wipe the save below.
        viewModel.deleteAllData().settle()
        try {
            await { if (runBlocking { repo.current() } == null) Unit else null }
        } catch (e: AssertionError) {
            throw AssertionError("first delete never cleared; error=" + viewModel.errorMessage.value, e)
        }
        repeat(20) { shadowOf(Looper.getMainLooper()).idle(); Thread.sleep(25) }
        viewModel.saveShiftSleep(tomorrow)
        val saved = try {
            await { repo.current() }
        } catch (e: AssertionError) {
            throw AssertionError("save never landed; error=" + viewModel.errorMessage.value, e)
        }
        assertEquals(tomorrow.startDay, saved.startDay)
        assertEquals(ShiftSleepKind.NIGHT, saved.kind)
        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(shiftSleep = repo.current()) })
        assertEquals("night", export.getJSONObject("shiftSleep").getString("kind"))
        assertEquals(30, export.getJSONObject("shiftSleep").getInt("commute"))
        // After a time-zone change (TimeChangeReceiver), the caffeine reminder follows the local clock.
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        runBlocking { repo.save(tomorrow) }
        val zoneBefore = java.util.TimeZone.getDefault()
        try {
            val tokyo = ZoneId.of("Asia/Tokyo")
            java.util.TimeZone.setDefault(java.util.TimeZone.getTimeZone(tokyo))
            runBlocking { app.container.syncNurseReminders(ExistingWorkPolicy.REPLACE) }
            val minute = tomorrow.plan!!.minute(com.burnoutguard.core.ShiftSleepItemId.CAFFEINE_CUTOFF)!!
            val expected = java.time.Duration.between(java.time.Instant.now(), tomorrow.timeOf(minute, tokyo).toInstant()).toMillis()
            val delay = WorkManager.getInstance(app).getWorkInfosForUniqueWork(ReminderKind.SHIFT_CAFFEINE.workName).get()
                .single { it.state == WorkInfo.State.ENQUEUED }.initialDelayMillis
            assertTrue("delay $delay, expected about $expected", kotlin.math.abs(delay - expected) < 120_000)
        } finally {
            java.util.TimeZone.setDefault(zoneBefore)
        }
        viewModel.deleteAllData().settle()
        await { if (runBlocking { repo.current() } == null) Unit else null }
        assertFalse(runBlocking { app.container.checkInRepository.exportJson(shiftSleep = repo.current()) }.contains("shiftSleep"))
    }

    private fun <T : Any> await(read: suspend () -> T?): T {
        repeat(1200) { // up to 30 s: CI runners are slower than local machines
            shadowOf(Looper.getMainLooper()).idle()
            runBlocking { read() }?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }
}
