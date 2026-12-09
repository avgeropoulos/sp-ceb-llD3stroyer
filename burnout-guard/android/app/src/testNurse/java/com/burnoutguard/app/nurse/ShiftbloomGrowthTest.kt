package com.burnoutguard.app.nurse

import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppLinks
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.CareMoment
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.data.ReviewRecord
import com.burnoutguard.app.growth.ProgressShare
import com.burnoutguard.app.growth.RecordingStoreReview
import com.burnoutguard.app.growth.ShareCardData
import com.burnoutguard.app.ui.screens.CareMomentsHost
import com.burnoutguard.app.ui.screens.OnboardingScreen
import com.burnoutguard.app.ui.screens.PaywallScreen
import com.burnoutguard.app.ui.screens.QueuedCareMoment
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.screens.YourProgressScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.CareEvent
import com.burnoutguard.core.CareKind
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ReviewMoment
import java.io.File
import java.time.LocalDate
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Shiftbloom's growth features (docs/SHIFTBLOOM-GROWTH.md): review asks, sharing, inviting and first impressions. */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS-w411dp-h891dp-xhdpi")
class ShiftbloomGrowthTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val app get() = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
    private val link = "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html"
    private val leafy = ShareCardData(level = 4, levelName = "Leafy", streak = 8, total = 320, milestones = 6)

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
    }

    // ---------------------------------------------------------------------------------------------
    // Part 1: the store review prompt
    // ---------------------------------------------------------------------------------------------

    /** One test, because each DataStore is a single instance for the whole test run. */
    @Test
    fun theReviewIsAskedOnlyWhenThePolicySaysYesAndDeleteClearsTheDates() {
        val realToday = DayKey(LocalDate.now())
        val container = app.container
        val fake = RecordingStoreReview()
        container.storeReview = fake
        val reviews = container.reviewRepository
        AppViewModel(container, clock = { realToday }).deleteAllData().settle()
        // As on the first open after Delete.
        val vm = AppViewModel(container, clock = { realToday })
        vm.progressStart?.settle()
        vm.firstOpenNoted!!.settle()
        val activity = compose.activity
        fun streak(days: Int) = runBlocking {
            container.nurseProgressRepository.update { r -> r.copy(events = (0 until days).map { CareEvent(realToday.adding(-it), CareKind.CHECK_IN) }) }
        }
        fun openedDaysAgo(days: Int) = runBlocking {
            reviews.clear()
            reviews.noteFirstOpen(realToday.adding(-days))
        }

        // The first open is recorded once; on the first day it is too early.
        assertEquals(ReviewRecord(firstOpen = realToday), runBlocking { reviews.current() })
        streak(5)
        vm.reviewMoment(ReviewMoment.GOAL_MET, activity)!!.settle()
        assertEquals(0, fake.asks)

        // Opened 10 days ago with a 5 day streak: the goal moment asks, and today is recorded.
        openedDaysAgo(10)
        vm.reviewMoment(ReviewMoment.GOAL_MET, activity)!!.settle()
        assertEquals(1, fake.asks)
        assertEquals(listOf(realToday), runBlocking { reviews.current() }.asks)
        // Not again within 60 days, at any moment.
        vm.reviewMoment(ReviewMoment.LEVEL_UP, activity)!!.settle()
        vm.reviewMoment(ReviewMoment.MILESTONE, activity)!!.settle()
        assertEquals(1, fake.asks)

        // A short streak: no.
        openedDaysAgo(10)
        streak(2)
        vm.reviewMoment(ReviewMoment.LEVEL_UP, activity)!!.settle()
        assertEquals(0, runBlocking { reviews.current() }.asks.size)

        // Keep going and the milestone row ask too.
        streak(5)
        vm.reviewMoment(ReviewMoment.LEVEL_UP, activity)!!.settle()
        assertEquals(2, fake.asks)
        openedDaysAgo(10)
        vm.reviewMoment(ReviewMoment.MILESTONE, activity)!!.settle()
        assertEquals(3, fake.asks)

        // A low mood today: no.
        openedDaysAgo(10)
        vm.saveCheckIn(sleep = 3, energy = 3, mood = 2, bodySignals = emptySet(), hadDowntime = true, tookLunchBreak = null)
        await { runBlocking { container.checkInRepository.checkIns() }.firstOrNull { it.day == realToday } }
        vm.reviewMoment(ReviewMoment.GOAL_MET, activity)!!.settle()
        assertEquals(3, fake.asks)

        // A hard shift today: no.
        vm.deleteAllData().settle()
        openedDaysAgo(10)
        streak(5)
        vm.saveHardShift(listOf("Tired"), "")
        await { runBlocking { container.nurseToolsRepository.current() }.hardShifts.firstOrNull() }
        vm.reviewMoment(ReviewMoment.GOAL_MET, activity)!!.settle()
        assertEquals(3, fake.asks)
        // Without an activity nothing is asked or recorded.
        assertNull(vm.reviewMoment(ReviewMoment.GOAL_MET, null))

        // Never exported; Delete clears the first open and the asks.
        val export = runBlocking { container.checkInRepository.exportJson() }
        assertFalse(export.contains("firstOpen"))
        assertFalse(export.contains("\"asks\""))
        runBlocking { reviews.recordAsk(realToday) }
        vm.deleteAllData().settle()
        assertEquals(ReviewRecord(), runBlocking { reviews.current() })
    }

    /** The goal moment's close and "Keep going" are the moments; the level-up sheet has "Share". */
    @Test
    fun theMomentsAskAfterTheyEnd() {
        val done = mutableListOf<Long>()
        val reviews = mutableListOf<ReviewMoment>()
        var shares = 0
        var moments by mutableStateOf(
            listOf(
                QueuedCareMoment(1, CareMoment.GoalMet(today = 20, goal = 20, streak = 7, shieldEarned = false)),
                QueuedCareMoment(2, CareMoment.LevelUp(5, 6, "Blooming")),
            ),
        )
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Box(Modifier.fillMaxSize()) {
                    CareMomentsHost(
                        moments,
                        onDone = { id ->
                            done += id
                            moments = moments.filterNot { it.id == id }
                        },
                        reduceMotion = true,
                        onShare = { shares++ },
                        onReview = { reviews += it },
                    )
                }
            }
        }
        compose.mainClock.advanceTimeBy(500)
        compose.onNodeWithContentDescription("Share my progress as an image").assertExists()
        compose.onNodeWithText("Daily goal met!").performClick()
        compose.mainClock.advanceTimeBy(100)
        assertEquals(listOf(1L), done)
        assertEquals(listOf(ReviewMoment.GOAL_MET), reviews)

        compose.mainClock.advanceTimeBy(5_000)
        compose.onNodeWithText("You grew to Blooming!").assertExists()
        // (No scrolling here: with the clock held, a scroll animation never ends.)
        compose.onNodeWithContentDescription("Share my progress as an image").performClick()
        assertEquals(1, shares)
        assertEquals(listOf(1L), done)
        compose.onNodeWithText("Keep going").performClick()
        compose.mainClock.advanceTimeBy(100)
        assertEquals(listOf(1L, 2L), done)
        assertEquals(listOf(ReviewMoment.GOAL_MET, ReviewMoment.LEVEL_UP), reviews)
    }

    /** "Share" on the goal moment keeps it open while the share sheet shows; a tap still closes it. */
    @Test
    fun shareKeepsTheGoalMomentOpen() {
        var shares = 0
        var closed = 0
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                com.burnoutguard.app.ui.screens.GoalMoment(
                    CareMoment.GoalMet(20, 20, 7, false), onDismiss = { closed++ }, reduceMotion = true, onShare = { shares++ },
                )
            }
        }
        compose.mainClock.advanceTimeBy(500)
        compose.onNodeWithContentDescription("Share my progress as an image").performClick()
        assertEquals(1, shares)
        compose.mainClock.advanceTimeBy(5_000)
        assertEquals(0, closed)
        compose.onNodeWithText("Daily goal met!").performClick()
        compose.mainClock.advanceTimeBy(100)
        assertEquals(1, closed)
    }

    @Test
    fun theGoalMomentClosingByItselfAsksAndWithoutShareThereIsNoButton() {
        val reviews = mutableListOf<ReviewMoment>()
        compose.mainClock.autoAdvance = false
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                Box(Modifier.fillMaxSize()) {
                    CareMomentsHost(
                        listOf(QueuedCareMoment(1, CareMoment.GoalMet(20, 20, 3, false))),
                        onDone = {}, reduceMotion = true, onReview = { reviews += it },
                    )
                }
            }
        }
        compose.mainClock.advanceTimeBy(500)
        compose.onNodeWithContentDescription("Share my progress as an image").assertDoesNotExist()
        compose.mainClock.advanceTimeBy(3_000)
        assertEquals(listOf(ReviewMoment.GOAL_MET), reviews)
    }

    // ---------------------------------------------------------------------------------------------
    // Parts 2 and 3: the share card and the invite
    // ---------------------------------------------------------------------------------------------

    @Test
    fun theShareIntentHasTheCardImageAndOnlyTheShareText() {
        assertEquals(link, AppLinks.SHARE)
        val intent = ProgressShare.shareIntent(app, leafy)
        assertEquals(Intent.ACTION_SEND, intent.action)
        assertEquals("image/png", intent.type)
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)
        assertEquals("Growing with Shiftbloom $link", text)
        // No numbers from the user's data, and nothing about their health.
        for (word in listOf("Leafy", "320", "8 day", "milestone", "streak", "score", "mood", "sleep", "shift")) {
            assertFalse(word, text!!.replace("Shiftbloom", "").contains(word, ignoreCase = true))
        }
        assertTrue(intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
        @Suppress("DEPRECATION")
        val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)!!
        assertEquals("${app.packageName}.shifts", uri.authority)
        assertEquals(uri, intent.clipData!!.getItemAt(0).uri)
        val file = File(File(app.cacheDir, "shared-progress"), "Shiftbloom-progress.png")
        assertTrue(file.exists())
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, options)
        assertEquals(1080, options.outWidth)
        assertEquals(1350, options.outHeight)
        assertEquals("Leafy. Level 4. 8 day streak. 320 care points. 6 milestones", leafy.summary)

        // "Share my progress" opens the share sheet with it. (One test: FileProvider keeps its
        // paths for the whole run, and each Robolectric test has its own cache folder.)
        assertTrue(ProgressShare.shareProgress(compose.activity, leafy))
        val started = shadowOf(compose.activity).nextStartedActivity
        assertEquals(Intent.ACTION_CHOOSER, started.action)
        @Suppress("DEPRECATION")
        val inner = started.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)!!
        assertEquals("image/png", inner.type)
        assertEquals("Growing with Shiftbloom $link", inner.getStringExtra(Intent.EXTRA_TEXT))
        // Before progress is read there is nothing to share.
        assertFalse(ProgressShare.shareProgress(compose.activity, null))
    }

    @Test
    fun theInviteIntentIsPlainText() {
        val intent = ProgressShare.inviteIntent()
        assertEquals(Intent.ACTION_SEND, intent.action)
        assertEquals("text/plain", intent.type)
        assertEquals(
            "I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check. Thought you might like it: $link",
            intent.getStringExtra(Intent.EXTRA_TEXT),
        )
        assertNull(intent.getStringExtra(Intent.EXTRA_STREAM))
        // Tapping Invite opens the share sheet with it.
        assertTrue(ProgressShare.invite(compose.activity))
        val started = shadowOf(compose.activity).nextStartedActivity
        assertEquals(Intent.ACTION_CHOOSER, started.action)
        @Suppress("DEPRECATION")
        val inner = started.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)!!
        assertEquals("text/plain", inner.type)
        assertTrue(inner.getStringExtra(Intent.EXTRA_TEXT)!!.endsWith(link))
    }

    @Test
    fun yourProgressHasShareAndInvite() {
        var shares = 0
        var invites = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                YourProgressScreen(
                    NurseProgressSamples.leafy, today = DayKey(2026, 12, 7), onBack = {}, onOpenMilestones = {},
                    onShare = { shares++ }, onInvite = { invites++ },
                )
            }
        }
        compose.onNodeWithContentDescription("Share my progress as an image").performScrollTo().performClick()
        assertEquals(1, shares)
        compose.onNodeWithText("Know someone running on empty? Send them Shiftbloom.", useUnmergedTree = true).performScrollTo().assertExists()
        compose.onNodeWithText("Invite a nurse friend", useUnmergedTree = true).performScrollTo().performClick()
        assertEquals(1, invites)
    }

    @Test
    fun yourProgressWithoutCallbacksHasNeither() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                YourProgressScreen(NurseProgressSamples.leafy, today = DayKey(2026, 12, 7), onBack = {}, onOpenMilestones = {})
            }
        }
        compose.onNodeWithContentDescription("Share my progress as an image").assertDoesNotExist()
        compose.onNodeWithText("Invite a nurse friend", useUnmergedTree = true).assertDoesNotExist()
    }

    @Test
    fun settingsHasInviteANurseFriend() {
        var invites = 0
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                SettingsScreen(
                    settings = AppSettings(hasOnboarded = true), onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> },
                    onSetWeeklyRecap = { true }, onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {},
                    onRestore = {}, subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
                    careGoal = 20, onInvite = { invites++ },
                )
            }
        }
        compose.onNodeWithText("Invite a nurse friend", useUnmergedTree = true).performScrollTo().performClick()
        compose.onNodeWithText("Know someone running on empty? Send them Shiftbloom.", useUnmergedTree = true).assertExists()
        assertEquals(1, invites)
    }

    // ---------------------------------------------------------------------------------------------
    // Part 4: first impression
    // ---------------------------------------------------------------------------------------------

    @Test
    fun onboardingWelcomesToShiftbloom() {
        compose.setContent { BurnoutGuardTheme(darkTheme = false) { OnboardingScreen { _, _, _, _ -> } } }
        compose.onNodeWithText("Welcome to Shiftbloom").assertExists()
        compose.onNodeWithText("Burnout care for nurses, built around every shift.").assertExists()
        val title = compose.onNodeWithText("Welcome to Shiftbloom").fetchSemanticsNode().positionInRoot.y
        val line = compose.onNodeWithText("Burnout care for nurses, built around every shift.").fetchSemanticsNode().positionInRoot.y
        assertTrue(title < line)
    }

    @Test
    fun thePaywallsPlanHeadlineHasTheJoinLineAndNoCount() {
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                PaywallScreen(
                    plans = emptyList(), isPurchasing = false, errorMessage = null, showDebugBypass = false,
                    onPurchase = {}, onReload = {}, onRestore = {}, onOpenTerms = {}, onOpenPrivacy = {},
                    onDebugBypass = {}, onDismissError = {}, nurseMap = BurnoutMapSamples.record, today = NurseStoreSampleData.today,
                )
            }
        }
        val headline = compose.onNodeWithText("Your 12-week plan is ready").fetchSemanticsNode().positionInRoot.y
        val join = compose.onNodeWithText("Join nurses who are planning rest around every shift.")
        join.assertExists()
        assertTrue(headline < join.fetchSemanticsNode().positionInRoot.y)
        compose.onNodeWithText("Join", substring = true).assertExists()
    }

    private fun <T : Any> await(read: () -> T?): T {
        repeat(1200) {
            shadowOf(Looper.getMainLooper()).idle()
            read()?.let { return it }
            Thread.sleep(25)
        }
        throw AssertionError("timed out")
    }
}

/** The share card for the store and the docs: android/store/shiftbloom-share-card.png (Leafy, an 8 day streak, 320 care points, 6 milestones). */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "en-rUS")
class ShareCardPictureTest {
    @Test
    fun shareCard() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val bitmap = ProgressShare.renderCard(context, ShareCardData(level = 4, levelName = "Leafy", streak = 8, total = 320, milestones = 6))
        assertEquals(1080, bitmap.width)
        assertEquals(1350, bitmap.height)
        val dir = System.getProperty("widgetPreviewDir")?.let(::File)
        assertNotNull(dir)
        dir!!.mkdirs()
        File(dir, "shiftbloom-share-card.png").outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
    }
}
