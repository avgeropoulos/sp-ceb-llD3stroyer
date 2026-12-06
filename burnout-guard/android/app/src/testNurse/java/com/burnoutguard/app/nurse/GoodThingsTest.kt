package com.burnoutguard.app.nurse

import android.Manifest
import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Looper
import androidx.compose.foundation.verticalScroll
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.MainActivity
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.screens.GoodThingsCard
import com.burnoutguard.app.ui.screens.GoodThingsEntryContent
import com.burnoutguard.app.ui.screens.MyPlanScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsEntry
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.Outlook
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

/** Three good things on My plan and Today (docs/NURSE-SHIFTS.md part 2). */
@RunWith(AndroidJUnit4::class)
class GoodThingsTest {
    @get:Rule
    val compose = createComposeRule()

    private val today = DayKey(2026, 12, 5)

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo().assertExists()
    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()

    private fun entry(existing: GoodThingsEntry?, onSave: (List<GoodThing>) -> Unit) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) { Scrolling { GoodThingsEntryContent(existing, onSave) } }
    }

    @Test
    fun theEntrySavesWhatWasWritten() {
        val saved = mutableListOf<List<GoodThing>>()
        entry(null) { saved += it }
        shown("Three good things")
        assertEquals(3, compose.onAllNodesWithText("What went well?").fetchSemanticsNodes().size)
        assertEquals(3, compose.onAllNodesWithText("Why did it happen?").fetchSemanticsNodes().size)
        compose.onNodeWithText("Save").performScrollTo().assertIsNotEnabled()
        shown("Only you can see these. They stay on your phone.")
        // A prompt chip fills the first empty field; the chips move to the next one.
        tap("A colleague helped me")
        compose.onAllNodesWithText("A colleague helped me").fetchSemanticsNodes().size.let { assertEquals(1, it) }
        compose.onAllNodesWithText("Why did it happen?")[0].performTextInput("We were two nurses short")
        compose.onAllNodesWithText("What went well?")[0].performTextInput("x".repeat(250))
        tap("Save")
        val items = saved.single()
        assertEquals(GoodThing("A colleague helped me", "We were two nurses short"), items[0])
        // Up to 200 characters.
        assertEquals(200, items[1].what.length)
        assertEquals(2, items.size)
    }

    @Test
    fun editingStartsFromTheSavedEntry() {
        val saved = mutableListOf<List<GoodThing>>()
        entry(GoodThingsEntry(today, listOf(GoodThing("I took a real break", "I asked for cover")))) { saved += it }
        shown("I took a real break")
        shown("I asked for cover")
        // A prompt already written is not offered again.
        compose.onNodeWithText("A colleague helped me").assertExists()
        compose.onNodeWithText("Save").performScrollTo().assertIsEnabled()
        tap("Something made me laugh")
        tap("Save")
        assertEquals(listOf(GoodThing("I took a real break", "I asked for cover"), GoodThing("Something made me laugh", "")), saved.single())
    }

    private fun card(record: GoodThingsRecord, onWrite: () -> Unit = {}, sources: MutableList<String> = mutableListOf()) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            Scrolling {
                GoodThingsCard(record, today, onWrite = onWrite, onOpenSource = { sources += it }, onSetReminder = { false }, onSetReminderTime = { _, _ -> })
            }
        }
    }

    @Test
    fun theCardBeforeTonightsEntry() {
        var writes = 0
        val sources = mutableListOf<String>()
        card(GoodThingsRecord(), onWrite = { writes++ }, sources = sources)
        shown("Three good things")
        shown("Each evening, write down three things that went well today, and why. It takes about two minutes.")
        tap("Write tonight's three")
        assertEquals(1, writes)
        // No count and no past entries yet.
        compose.onNodeWithText("good things noted", substring = true).assertDoesNotExist()
        compose.onNodeWithText("See past entries").assertDoesNotExist()
        shown("Remind me each evening")
        compose.onNodeWithText("9:00", substring = true).performScrollTo().assertExists()
        tap("See the research")
        tap("Source: Sexton et al., 2019")
        assertEquals(listOf("three-good-things-hcw,three-good-things-nurses-rct", "three-good-things-hcw"), sources)
    }

    @Test
    fun theCardOnceDoneCountsAndListsPastEntries() {
        var writes = 0
        val record = GoodThingsRecord()
            .saving(today, listOf(GoodThing("A patient or family thanked me"), GoodThing("I took a real break")))
            .saving(today.adding(-3), listOf(GoodThing("Something made me laugh", "Night shift humour")))
            .saving(today.adding(-40), listOf(GoodThing("Too old to count")))
        card(record, onWrite = { writes++ })
        shown("Done for today")
        compose.onNodeWithText("Write tonight's three").assertDoesNotExist()
        tap("Edit")
        assertEquals(1, writes)
        shown("3 good things noted in the last 30 days")
        tap("See past entries")
        shown("Past entries")
        shown("Night shift humour")
        compose.onNodeWithText("Too old to count").assertDoesNotExist()
        // Newest first.
        val tonight = compose.onNodeWithText("A patient or family thanked me").fetchSemanticsNode().positionInRoot.y
        val earlier = compose.onNodeWithText("Something made me laugh").fetchSemanticsNode().positionInRoot.y
        assertTrue(tonight < earlier)
    }

    @Test
    fun oneThingSaysThing() {
        card(GoodThingsRecord().saving(today, listOf(GoodThing("A colleague helped me"))))
        shown("1 good thing noted in the last 30 days")
    }

    @Test
    fun myPlanShowsTheCardBelowYourPlan() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                MyPlanScreen(BurnoutMapSamples.record, today = today, onOpenSettings = {}, onStart = {}, onOpenStep = {}, goodThings = GoodThingsRecord())
            }
        }
        compose.onNodeWithText("Write tonight's three").performScrollTo()
        val plan = compose.onNodeWithText("Your plan").fetchSemanticsNode().positionInRoot.y
        val card = compose.onNodeWithText("Write tonight's three").fetchSemanticsNode().positionInRoot.y
        val helps = compose.onNodeWithText("What helps most for you").fetchSemanticsNode().positionInRoot.y
        assertTrue(plan < card && card < helps)
    }

    private fun today(hour: Int, done: Boolean?, onWrite: () -> Unit = {}) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            TodayScreen(
                today = today, checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                hour = hour, goodThingsDone = done, onWriteGoodThings = onWrite,
            )
        }
    }

    @Test
    fun todaysRowShowsFromSixInTheEvening() {
        today(17, done = false)
        compose.onNodeWithText("Three good things tonight?").assertDoesNotExist()
    }

    @Test
    fun todaysRowAfterSixUntilDone() {
        var writes = 0
        today(18, done = false) { writes++ }
        shown("Three good things tonight?")
        // Under the quick tiles; "Your next step" is still the plan's.
        val tiles = compose.onNodeWithText("Sleep plan").fetchSemanticsNode().positionInRoot.y
        val row = compose.onNodeWithText("Three good things tonight?").fetchSemanticsNode().positionInRoot.y
        assertTrue(tiles < row)
        tap("Write")
        assertEquals(1, writes)
    }

    @Test
    fun todaysRowIsGoneOnceDone() {
        today(21, done = true)
        compose.onNodeWithText("Three good things tonight?").assertDoesNotExist()
    }

    @Test
    fun theEveningReminderOpensTheEntry() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        shadowOf(context as Application).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        Notifications.post(context, ReminderKind.GOOD_THINGS)
        val manager = shadowOf(context.getSystemService(NotificationManager::class.java))
        val posted = manager.getNotification(ReminderKind.GOOD_THINGS.notificationId)
        assertEquals("Three good things", posted.extras.getString(Notification.EXTRA_TITLE))
        assertEquals("What went well today? Two minutes is enough.", posted.extras.getCharSequence(Notification.EXTRA_TEXT).toString())
        val intent = shadowOf(posted.contentIntent).savedIntent
        assertEquals(Routes.GOOD_THINGS, MainActivity.routeFor(intent.getStringExtra(Notifications.EXTRA_OPEN)))
    }

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun entriesAreSavedEditedExportedAndDeleted() {
        val app = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
        val viewModel = AppViewModel(app.container, clock = { today })
        val repo = app.container.goodThingsRepository
        viewModel.saveGoodThings(today, listOf(GoodThing("A colleague helped me", "Busy night"), GoodThing(""), GoodThing("I did something well")))
        await { repo.current().entry(today) }
        viewModel.saveGoodThings(today.adding(-1), listOf(GoodThing("I took a real break")))
        await { repo.current().takeIf { it.count(today) == 3 } }
        // Editing replaces tonight's entry.
        viewModel.saveGoodThings(today, listOf(GoodThing("A colleague helped me", "Busy night")))
        await { repo.current().takeIf { it.count(today) == 2 } }
        val export = JSONObject(runBlocking { app.container.checkInRepository.exportJson(goodThings = repo.current()) })
        val entries = export.getJSONObject("threeGoodThings").getJSONArray("entries")
        assertEquals(2, entries.length())
        val tonight = entries.getJSONObject(1)
        assertEquals("2026-12-05", tonight.getString("date"))
        assertEquals("Busy night", tonight.getJSONArray("items").getJSONObject(0).getString("why"))
        viewModel.deleteAllData().settle()
        await { if (runBlocking { repo.current() }.isEmpty) Unit else null }
        assertFalse(runBlocking { app.container.checkInRepository.exportJson(goodThings = repo.current()) }.contains("threeGoodThings"))
    }

    @androidx.compose.runtime.Composable
    private fun Scrolling(content: @androidx.compose.runtime.Composable () -> Unit) {
        androidx.compose.foundation.layout.Column(
            androidx.compose.ui.Modifier.verticalScroll(androidx.compose.foundation.rememberScrollState()),
        ) { content() }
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
