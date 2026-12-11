package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Looper
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.compose.foundation.verticalScroll
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.credentialReminderText
import com.burnoutguard.app.credentialReminders
import com.burnoutguard.app.formatMoney
import com.burnoutguard.app.parseAmount
import com.burnoutguard.app.INVALID_AMOUNT
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.endsFreeLook
import com.burnoutguard.app.ui.screens.AddCeContent
import com.burnoutguard.app.ui.screens.CheckInFlowScreen
import com.burnoutguard.app.ui.screens.CheckInAnswers
import com.burnoutguard.app.ui.screens.CredentialDetailScreen
import com.burnoutguard.app.ui.screens.CredentialsCard
import com.burnoutguard.app.ui.screens.HardShiftScreen
import com.burnoutguard.app.ui.screens.HoursPayCard
import com.burnoutguard.app.ui.screens.InsightsPage
import com.burnoutguard.app.ui.screens.InsightsTabScreen
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.PICK_UP_RESULT_TAG
import com.burnoutguard.app.ui.screens.PaySettingsScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.PickUpScreen
import com.burnoutguard.app.ui.screens.SHIFT_DAY_SHEET_TAG
import com.burnoutguard.app.ui.screens.SleepTabScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CeEntry
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.Credential
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.HardShiftEntry
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.PaySettings
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** Hours and pay, "Should I pick up this shift?", licence and certifications, and After a hard shift (docs/NURSE-TOOLS.md). */
@RunWith(AndroidJUnit4::class)
class NurseToolsTest {
    @get:Rule
    val compose = createComposeRule()

    private val zone = ZoneId.of("America/New_York")
    /** Sunday, Dec 6 2026, mid-morning. */
    private val now = ZonedDateTime.of(2026, 12, 6, 10, 0, 0, 0, zone)
    private val today = DayKey(2026, 12, 6)
    private val pay = PaySettings(baseRateCents = 4250, eveningDiffCents = 200, nightDiffCents = 475, weekendDiffCents = 300)

    @Before
    fun englishDates() {
        Locale.setDefault(Locale.US)
    }

    /** Scrolls to the node when it sits in a scrolling screen (a card on its own doesn't scroll). */
    private fun androidx.compose.ui.test.SemanticsNodeInteraction.scrolled() = apply {
        try {
            performScrollTo()
        } catch (_: AssertionError) {
        }
    }

    private fun shown(text: String) = compose.onNodeWithText(text).scrolled().assertExists()
    private fun tap(text: String) = compose.onNodeWithText(text).scrolled().performClick()
    private fun night(d: DayKey) = RosterShift.defaults(d, ShiftSleepKind.NIGHT)
    private fun roster(vararg shifts: RosterShift) = shifts.fold(ShiftRoster()) { r, s -> r.setting(s.date, s) }
    private fun show(content: @androidx.compose.runtime.Composable () -> Unit) = compose.setContent { BurnoutGuardTheme(darkTheme = false) { content() } }

    // -----------------------------------------------------------------------------------------
    // Hours and pay
    // -----------------------------------------------------------------------------------------

    @Test
    fun theCardShowsThePeriodHoursMoneyAndWeeks() {
        // Four nights this week, and one in the previous period that doesn't count.
        val r = roster(night(today.adding(-10)), *(1..4).map { night(today.adding(it)) }.toTypedArray())
        var pickUp = 0
        show { HoursPayCard(pay, r, today, onOpenSettings = {}, onPickUp = { pickUp++ }) }
        shown("Hours and pay")
        shown("Dec 6 to Dec 19")
        shown("46 hours")
        shown("40 regular, 6 overtime")
        // The golden "four-nights-overtime" case, in the phone's currency.
        shown("About \$2,301.00 before tax")
        shown("An estimate from your shifts and pay settings, not a payslip.")
        shown("Week of Dec 6: 46 hours (6 overtime)")
        compose.onNodeWithText("Weeks over 48 hours", substring = true).assertDoesNotExist()
        tap("Should I pick up this shift?")
        assertEquals(1, pickUp)
        compose.onNodeWithContentDescription("Pay settings", substring = true).assertExists()
    }

    @Test
    fun aWeekOver48HoursLinksToTheHoursFinding() {
        val r = roster(*(1..5).map { night(today.adding(it)) }.toTypedArray())
        show { HoursPayCard(pay, r, today, onOpenSettings = {}, onPickUp = {}) }
        shown("57.5 hours")
        shown("Weeks over 48 hours go with more burnout in the national survey. Protect your days off after this one.")
        shown("Source: 2022 National Sample Survey of Registered Nurses (HRSA), our analysis of 41,198 nurses")
    }

    @Test
    fun withoutAPayRateOnlyHoursAndARowToAddOne() {
        var opened = 0
        show { HoursPayCard(PaySettings(), roster(night(today.adding(1))), today, onOpenSettings = { opened++ }, onPickUp = {}) }
        shown("11.5 hours")
        shown("11.5 regular")
        compose.onNodeWithText("before tax", substring = true).assertDoesNotExist()
        tap("Add your pay rate to see an estimate.")
        assertEquals(1, opened)
    }

    @Test
    fun paySettingsAreSavedInCents() {
        var saved: PaySettings? = null
        show { PaySettingsScreen(null, today, onSave = { saved = it }, onBack = {}) }
        compose.onNodeWithText("Base rate per hour").performTextInput("42.50")
        compose.onNodeWithText("Night differential per hour").performTextInput("4,75")
        shown("30 minutes")
        shown("Sunday")
        shown("Overtime after 40 hours a week at 1.5x")
        shown("Many employers have their own overtime rules. Check yours.")
        tap("Weekly")
        tap("Save")
        val s = saved!!
        assertEquals(4250L, s.baseRateCents)
        assertEquals(475L, s.nightDiffCents)
        assertEquals(0L, s.eveningDiffCents)
        assertEquals(30, s.unpaidBreak)
        assertEquals(PaySettings.SUNDAY, s.weekStarts)
        assertTrue(s.overtime)
        assertEquals(1, s.periodWeeks)
        assertEquals(today, s.periodStart)
    }

    @Test
    fun amountsAndMoneyFollowThePhone() {
        assertEquals(4250L, parseAmount("42.5"))
        assertEquals(4250L, parseAmount("\$42.50"))
        assertNull(parseAmount(" "))
        assertEquals(INVALID_AMOUNT, parseAmount("4.2.5"))
        assertEquals("\$670.87", formatMoney(67087, Locale.US))
        assertEquals("670,87 €", formatMoney(67087, Locale.GERMANY).replace(' ', ' '))
    }

    // -----------------------------------------------------------------------------------------
    // "Should I pick up this shift?"
    // -----------------------------------------------------------------------------------------

    private val profile = com.burnoutguard.core.NurseProfile(
        com.burnoutguard.core.NurseSex.FEMALE, 31, 6, 36, com.burnoutguard.core.CareSetting.HOSPITAL, true,
        com.burnoutguard.core.ShiftLength.TWELVE_PLUS, com.burnoutguard.core.BreakAccess.SOMETIMES, 5,
    )

    @Test
    fun aFourthNightTipsTheWeekIntoOvertime() {
        val added = mutableListOf<RosterShift>()
        val r = roster(*(1..3).map { night(today.adding(it)) }.toTypedArray())
        show {
            PickUpScreen(
                roster = r, settings = pay, map = NurseMapRecord(profile = profile), commute = 30, now = now,
                initialDate = today.adding(4), onAdd = { added += it }, onBack = {}, onOpenSource = {},
            )
        }
        tap("Night")
        fun result(text: String) = compose.onNode(hasText(text) and hasTestTag(PICK_UP_RESULT_TAG)).performScrollTo().assertExists()
        result("+11.5 hours, about +\$670.87 before tax")
        result("6 of those hours are overtime.")
        result("That week: 34.5 hours, then 46.")
        result("If extra shifts like this became a weekly habit: your work load would go from heavier than 69 to heavier than 93 of 100 US nurses.")
        // The run of nights it makes, from the My shifts engine.
        shown("4 nights in a row from Monday. Fatigue tends to build by the second and third night.")
        // The sleep plan.
        shown("Your sleep plan for this shift")
        shown("Your call. Extra money can matter a lot; so can rest.")
        tap("Add to my shifts")
        assertEquals(listOf(RosterShift(today.adding(4), ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)), added)
    }

    @Test
    fun withoutAPayRateOrAMapOnlyHours() {
        show {
            PickUpScreen(
                roster = ShiftRoster(), settings = PaySettings(), map = NurseMapRecord(), commute = 30, now = now,
                initialDate = null, onAdd = {}, onBack = {}, onOpenSource = {},
            )
        }
        compose.onNode(hasText("+11.5 hours") and hasTestTag(PICK_UP_RESULT_TAG)).assertExists()
        compose.onNodeWithText("of those hours are overtime", substring = true).assertDoesNotExist()
        compose.onNodeWithText("weekly habit", substring = true).assertDoesNotExist()
        shown("Not this time")
    }

    @Test
    fun theDaySheetOfAnEmptyDayOffersToThinkItThrough() {
        val asked = mutableListOf<DayKey>()
        show {
            SleepTabScreen(
                saved = null, latestShift = null, hasAccess = true, onChange = { emptyMap() }, onOpenSource = {}, onSeePlans = {},
                onOpenSettings = {}, lately = null, now = now, roster = roster(night(today.adding(1))), onPickUp = { asked += it },
            )
        }
        // A day with a shift: no row.
        compose.onNodeWithContentDescription("Mon, Dec 7, Night, 7:00 PM to 7:00 AM").performScrollTo().performClick()
        compose.waitForIdle()
        compose.onNode(hasText("Thinking of picking it up?") and hasAnyAncestor(hasTestTag(SHIFT_DAY_SHEET_TAG))).assertDoesNotExist()
        compose.onNodeWithText("Save").performClick()
        compose.waitForIdle()
        compose.onNodeWithContentDescription("Today, Sun, Dec 6, Off").performScrollTo().performClick()
        compose.waitForIdle()
        compose.onNode(hasText("Thinking of picking it up?") and hasAnyAncestor(hasTestTag(SHIFT_DAY_SHEET_TAG))).performScrollTo().performClick()
        compose.waitForIdle()
        assertEquals(listOf(today), asked)
    }

    // -----------------------------------------------------------------------------------------
    // Licence and certifications
    // -----------------------------------------------------------------------------------------

    private val tools = NurseToolsRecord(
        credentials = listOf(
            Credential("rn", "RN licence", DayKey(2027, 6, 30), 30.0),
            Credential("bls", "BLS", DayKey(2027, 2, 1)),
            Credential("acls", "ACLS", DayKey(2026, 11, 30)),
        ),
        ceEntries = listOf(
            CeEntry("a", "rn", DayKey(2025, 8, 1), "Sepsis update", "ANCC", 10.0),
            CeEntry("b", "rn", DayKey(2026, 3, 15), "Pain management", "", 7.5),
        ),
    )

    @Test
    fun theEmptyCardInvitesToAdd() {
        var added = 0
        show { CredentialsCard(NurseToolsRecord(), today, onAdd = { added++ }, onOpen = {}) }
        shown("My license and certifications")
        shown("Keep your license and certifications in one place, with reminders before they expire.")
        tap("Add")
        assertEquals(1, added)
    }

    @Test
    fun rowsAreSortedByExpiryWithChipsAndCe() {
        val opened = mutableListOf<String>()
        show { CredentialsCard(tools, today, onAdd = {}, onOpen = { opened += it }) }
        // One summary per row for screen readers, in expiry order.
        compose.onNodeWithContentDescription("ACLS. Expires Nov 30, 2026, Expired").assertExists()
        compose.onNodeWithContentDescription("BLS. Expires Feb 1, 2027, 57 days left").assertExists()
        compose.onNodeWithContentDescription("RN licence. Expires Jun 30, 2027, 6 months left. 17.5 of 30 CE hours").performClick()
        assertEquals(listOf("rn"), opened)
    }

    @Test
    fun theDetailShowsTheCycleAndPaceAndRenews() {
        var deleted = 0
        show {
            CredentialDetailScreen(
                tools.credentials.first(), tools, today, onAddCe = {}, onRenew = {}, onDelete = { deleted++ },
                onSetReminders = { true }, onBack = {},
            )
        }
        shown("Expires Jun 30, 2027")
        shown("Renewal cycle: 2 years")
        shown("17.5 of 30 CE hours")
        shown("2 hours a month to finish on time")
        // The cycle's entries, newest first.
        shown("Pain management")
        shown("Sepsis update")
        shown("Add CE hours")
        shown("Remind me before it expires")
        shown("Renewed")
        tap("Delete")
        compose.onAllNodesWithText("Delete")[1].performClick()
        assertEquals(1, deleted)
    }

    @Test
    fun ceHoursAreAddedToTheQuarterHour() {
        var saved: Pair<Double, DayKey>? = null
        var title = ""
        show {
            androidx.compose.foundation.layout.Column(androidx.compose.ui.Modifier.verticalScroll(androidx.compose.foundation.rememberScrollState())) {
                AddCeContent(today) { t, _, hours, date -> title = t; saved = hours to date }
            }
        }
        compose.onNodeWithText("Title").performTextInput("Sepsis update")
        compose.onNodeWithText("Sepsis update", substring = true).assertExists()
        compose.onNodeWithContentDescription("More hours").performClick()
        compose.onNodeWithContentDescription("More hours").performClick()
        shown("1.5 hours")
        tap("Save")
        assertEquals(1.5 to today, saved)
        assertEquals("Sepsis update", title)
    }

    @Test
    fun remindersAreScheduledAt9AndCancelled() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        WorkManagerTestInitHelper.initializeTestWorkManager(context)
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val record = tools.copy(credentials = tools.credentials + Credential("pals", "PALS", today.adding(20), reminders = false))
        val reminders = credentialReminders(record, now)
        // ACLS has expired and PALS is off. BLS (first by expiry): 30 and 7 days before; RN: all three.
        assertEquals(listOf("bls" to 30, "bls" to 7, "rn" to 90, "rn" to 30, "rn" to 7), reminders.map { it.credentialId to it.days })
        // Slots follow each credential's place by expiry (ACLS 0, BLS 1, RN 2) times 3, plus the reminder's.
        assertEquals(listOf(4, 5, 6, 7, 8), reminders.map { it.slot })
        assertEquals(ZonedDateTime.of(2027, 1, 2, 9, 0, 0, 0, zone), reminders.first().target)

        val scheduler = ReminderScheduler(context) { now }
        val work = WorkManager.getInstance(context)
        fun state(slot: Int) = work.getWorkInfosForUniqueWork(ReminderKind.CREDENTIAL.workName(slot)).get().lastOrNull()?.state
        assertTrue(scheduler.scheduleCredentialReminders(reminders))
        assertEquals(WorkInfo.State.ENQUEUED, state(4))
        assertEquals(WorkInfo.State.ENQUEUED, state(8))
        assertNull(state(0))
        scheduler.cancelCredentialReminders()
        assertEquals(WorkInfo.State.CANCELLED, state(4))
        assertEquals(WorkInfo.State.CANCELLED, state(8))
        shadowOf(context).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(scheduler.scheduleCredentialReminders(reminders))
    }

    @Test
    fun todaysReminderSurvivesARescheduleBefore9() {
        // The app starts at 8:00 on the day of the 30-day reminder: every reminder is set again,
        // and today's 9:00 must still be one of them (it is gone once 9:00 has passed).
        val record = NurseToolsRecord(credentials = listOf(Credential("bls", "BLS", today.adding(30))))
        val early = ZonedDateTime.of(2026, 12, 6, 8, 0, 0, 0, zone)
        assertEquals(listOf(30, 7), credentialReminders(record, early).map { it.days })
        assertEquals(ZonedDateTime.of(2026, 12, 6, 9, 0, 0, 0, zone), credentialReminders(record, early).first().target)
        assertEquals(listOf(7), credentialReminders(record, now).map { it.days })
    }

    @Test
    fun theReminderSaysWhatIsLeft() {
        val day = DayKey(2027, 5, 31)
        assertEquals(
            "RN licence expires in 30 days" to "12.5 CE hours still to go. Open the app to plan them.",
            credentialReminderText(tools, "rn", day),
        )
        assertEquals("BLS expires in 7 days" to "Renewal coming up. Open the app to see what's left.", credentialReminderText(tools, "bls", DayKey(2027, 1, 25)))
        // Deleted or switched off: nothing.
        assertNull(credentialReminderText(tools, "gone", day))
        assertNull(credentialReminderText(tools.saving(tools.credentials[1].copy(reminders = false)), "bls", DayKey(2027, 1, 25)))
        val context = ApplicationProvider.getApplicationContext<Context>()
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        Notifications.post(context, ReminderKind.CREDENTIAL, slot = 4, text = credentialReminderText(tools, "rn", day))
        val notification = shadowOf(context.getSystemService(NotificationManager::class.java)).getNotification(204)
        assertEquals("RN licence expires in 30 days", notification.extras.getString(Notification.EXTRA_TITLE))
        assertEquals("12.5 CE hours still to go. Open the app to plan them.", notification.extras.getCharSequence(Notification.EXTRA_TEXT).toString())
    }

    // -----------------------------------------------------------------------------------------
    // After a hard shift
    // -----------------------------------------------------------------------------------------

    @Test
    fun afterAHardShiftStepByStepAndSaved() {
        var saved: Pair<List<String>, String>? = null
        var breathing = 0
        show { HardShiftScreen(onClose = {}, onOpenBreathing = { breathing++ }, onOpenSleep = {}, onSave = { f, n -> saved = f to n }, onOpenSource = {}) }
        shown("Take a moment.")
        shown("If you can, stop for a few breaths. If someone died, many teams take a short pause to honor the person and the care they were given. You can do it alone, right now.")
        compose.onNodeWithText("Source: ", substring = true).performScrollTo().assertExists()
        compose.mainClock.autoAdvance = false
        tap("Begin the pause")
        compose.mainClock.advanceTimeBy(1_500)
        compose.onNodeWithText("seconds left", substring = true).assertExists()
        compose.mainClock.advanceTimeBy(46_000)
        compose.onNodeWithText("Thank you for taking that moment.").assertExists()
        compose.mainClock.autoAdvance = true
        tap("Next")
        shown("Notice how you are.")
        listOf("Sad", "Shaken", "Numb", "Angry", "Guilty", "Exhausted", "OK, actually").forEach { shown(it) }
        tap("Numb")
        tap("Sad")
        tap("Next")
        shown("One small thing for you.")
        tap("Two minutes of slow breathing")
        assertEquals(1, breathing)
        shown("Plan tonight's sleep")
        tap("Write it down")
        compose.onAllNodesWithText("Write it down")[1].performTextInput("We lost Mr. B at 3 AM.")
        tap("Next")
        shown("You don't have to carry this alone.")
        shown("988 Suicide and Crisis Lifeline (call or text 988)")
        shown("Call 988")
        shown("Your employee assistance program")
        shown("The number is usually on your badge card or HR page.")
        tap("Next")
        shown("Feelings: Sad, Numb")
        compose.onNodeWithText("Save").scrolled().assertIsEnabled().performClick()
        assertEquals(listOf("sad", "numb") to "We lost Mr. B at 3 AM.", saved)
        shown("Saved. Be gentle with yourself tonight.")
    }

    @Test
    fun afterAHardShiftIsFreeForEveryone() {
        // Opening it (or its breathing) never ends the first session's free look; paid screens do.
        assertFalse(endsFreeLook(Routes.HARD_SHIFT))
        assertFalse(endsFreeLook(Routes.HARD_SHIFT_BREATHING))
        // Its sources too (docs/SHIFTBLOOM-FIRST-WEEK.md follow-up): a source tapped inside it keeps the free look.
        assertFalse(endsFreeLook(Routes.SOURCES))
        assertTrue(endsFreeLook(Routes.PLAN))
        assertTrue(endsFreeLook(Routes.PAY_SETTINGS))
    }

    private fun today(onOpen: () -> Unit, card: Boolean = false, onOk: () -> Unit = {}) = show {
        TodayScreen(
            today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
            errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
            hour = 10, onOpenHardShift = onOpen, showHardShiftCard = card, onHardShiftOk = onOk,
        )
    }

    @Test
    fun todayHasTheRowAtTheBottom() {
        var opened = 0
        today({ opened++ })
        compose.onNodeWithContentDescription("Hard shift? Take a moment").performScrollTo().performClick()
        assertEquals(1, opened)
        compose.onNodeWithText("Yesterday was a hard shift. How are you today?").assertDoesNotExist()
    }

    @Test
    fun theNextDayCard() {
        var ok = 0
        var opened = 0
        today({ opened++ }, card = true, onOk = { ok++ })
        shown("Yesterday was a hard shift. How are you today?")
        tap("I'm OK")
        assertEquals(1, ok)
        compose.onAllNodesWithText("Take a moment")[0].performScrollTo().performClick()
        assertEquals(1, opened)
    }

    @Test
    fun myPlanLinksToIt() {
        var opened = 0
        show {
            MyPlanScreen(
                BurnoutMapSamples.record, today = today, onOpenSettings = {}, onStart = {}, onOpenStep = {},
                onAfterHardShift = { opened++ },
            )
        }
        tap("After a hard shift")
        assertEquals(1, opened)
    }

    @Test
    fun theLowestMoodOffersItAfterTheCheckIn() {
        var asked: CheckInAnswers? = null
        var called = 0
        show {
            CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, onHardShift = { asked = it; called++ }, onSave = {})
        }
        fun pick(text: String) = compose.onAllNodesWithText(text)[0].scrolled().performClick()
        pick("Well"); pick("Next")
        pick("Good"); pick("Next")
        pick("Very low"); pick("Next")
        pick("Next")
        pick("Night shift"); pick("Next")
        shown("Was it a hard shift? Take a moment.")
        // Before the recovery answer, the check-in isn't complete.
        tap("Was it a hard shift? Take a moment.")
        assertEquals(1, called)
        assertNull(asked)
        pick("Not really")
        tap("Was it a hard shift? Take a moment.")
        assertEquals(CheckIn.SCALE.first, asked!!.mood)
    }

    @Test
    fun aHigherMoodHasNoLink() {
        show { CheckInFlowScreen(existing = null, canCancel = true, onCancel = {}, onHardShift = {}, onSave = {}) }
        fun pick(text: String) = compose.onAllNodesWithText(text)[0].scrolled().performClick()
        pick("Well"); pick("Next")
        pick("Good"); pick("Next")
        pick("Low"); pick("Next")
        pick("Next")
        pick("Day shift"); pick("Next")
        compose.onNodeWithText("Was it a hard shift? Take a moment.").assertDoesNotExist()
    }

    @Test
    fun hardShiftsCountInYourMonth() {
        val data = NurseStoreSampleData
        show {
            InsightsTabScreen(
                page = InsightsPage.TRENDS, onPage = {}, onOpenSettings = {}, checkIns = data.checkIns, today = data.today,
                report = data.report, weekReview = data.weekReview, onOpenWeekReview = {}, outlook = data.outlook, savedField = "",
                onHowItWorks = {}, onOpenWhatIf = {}, onOpenSource = {}, hardShifts = listOf(data.today.adding(-3), data.today.adding(-9)),
            )
        }
        compose.onNodeWithContentDescription("Hard shifts: 2.", substring = true).assertExists()
        // Hours and pay is hidden without access (pay = null).
        compose.onNodeWithText("Hours and pay").assertDoesNotExist()
    }

    @Test
    fun theNursePaywallListsTheTools() {
        show {
            PaywallScreen(
                plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false, onPurchase = {},
                onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {}, onDebugBypass = {}, onDismissError = {},
            )
        }
        // SB-08: four benefits, in this order.
        compose.onNodeWithText("Sleep planned around every shift").performScrollTo()
        val sleep = compose.onNodeWithText("Sleep planned around every shift").fetchSemanticsNode().positionInRoot.y
        val payLine = compose.onNodeWithText("Should I pick up this shift? Hours and pay").fetchSemanticsNode().positionInRoot.y
        val cred = compose.onNodeWithText("License and CE reminders").fetchSemanticsNode().positionInRoot.y
        val plan = compose.onNodeWithText("Your 12-week plan, a minute at a time").fetchSemanticsNode().positionInRoot.y
        assertTrue("$sleep $payLine $cred $plan", sleep < payLine && payLine < cred && cred < plan)
    }

    // -----------------------------------------------------------------------------------------
    // Saved, exported, deleted
    // -----------------------------------------------------------------------------------------

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun theToolsAreSavedExportedAndDeletedAndTheRosterKeepsThePayPeriods() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
        shadowOf(app as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        val realToday = DayKey(java.time.LocalDate.now())
        val viewModel = AppViewModel(app.container, clock = { realToday })
        val repo = app.container.nurseToolsRepository
        viewModel.savePaySettings(pay)
        viewModel.saveCredential(Credential("rn", "RN license", realToday.adding(40), 20.0))
        viewModel.addCeEntry(CeEntry("a", "rn", realToday.adding(-5), "Pain", "ANCC", 2.5))
        viewModel.saveHardShift(listOf("sad"), "A long night")
        await { runBlocking { repo.current() }.takeIf { it.hardShifts.isNotEmpty() && it.ceEntries.isNotEmpty() && it.credentials.isNotEmpty() && it.paySettings != null } }
        // The credential's reminders: 30 and 7 days before (90 days before has passed).
        val work = WorkManager.getInstance(app)
        await { work.getWorkInfosForUniqueWork(ReminderKind.CREDENTIAL.workName(1)).get().lastOrNull()?.takeIf { it.state == WorkInfo.State.ENQUEUED } }
        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(nurseTools = repo.current()) })
        assertEquals(4250, export.getJSONObject("paySettings").getInt("baseRateCents"))
        assertEquals("RN license", export.getJSONArray("credentials").getJSONObject(0).getString("name"))
        assertEquals(2.5, export.getJSONArray("ceEntries").getJSONObject(0).getDouble("hours"), 0.0)
        assertEquals(HardShiftEntry(realToday, listOf("sad"), "A long night").note, export.getJSONArray("hardShifts").getJSONObject(0).getString("note"))

        // The roster keeps the previous pay period for Hours and pay.
        val longAgo = pay.previousPeriodStart(realToday)
        viewModel.saveRosterShift(longAgo, RosterShift.defaults(longAgo, ShiftSleepKind.DAY))
        await { runBlocking { app.container.shiftRosterRepository.current() }.on(longAgo) }
        viewModel.saveRosterShift(realToday.adding(1), RosterShift.defaults(realToday.adding(1), ShiftSleepKind.DAY))
        await { runBlocking { app.container.shiftRosterRepository.current() }.on(realToday.adding(1)) }
        assertTrue(runBlocking { app.container.shiftRosterRepository.current() }.on(longAgo) != null)

        viewModel.deleteAllData().settle()
        await { if (runBlocking { repo.current() }.isEmpty) Unit else null }
        val after = runBlocking { app.container.checkInRepository.exportJson(nurseTools = repo.current()) }
        for (key in listOf("paySettings", "credentials", "ceEntries", "hardShifts")) assertFalse(key, after.contains("\"$key\""))
        assertEquals(WorkInfo.State.CANCELLED, work.getWorkInfosForUniqueWork(ReminderKind.CREDENTIAL.workName(1)).get().last().state)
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
