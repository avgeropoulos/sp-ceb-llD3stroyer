package com.burnoutguard.app.nurse

import android.content.Context
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.work.testing.WorkManagerTestInitHelper
import com.burnoutguard.app.AppViewModel
import com.burnoutguard.app.BurnoutGuardApplication
import com.burnoutguard.app.ui.YourShiftbloom
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.AccessState
import com.burnoutguard.core.Credential
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseToolsRecord
import java.util.Locale
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/**
 * docs/SHIFTBLOOM-TRUST.md SB-04, driven through the real Your Shiftbloom with its pages: every
 * row it shows opens something (Time off, the story and Sources in Settings, a license's detail,
 * the map results), "See plans" opens the paywall and Back returns.
 */
@RunWith(AndroidJUnit4::class)
class YourShiftbloomFlowTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val app get() = ApplicationProvider.getApplicationContext<Context>() as BurnoutGuardApplication
    private val today = DayKey(2026, 12, 11)

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
    }

    @After
    fun clear() = runBlocking {
        app.container.nurseToolsRepository.clear()
        app.container.nurseProgressRepository.clear()
    }

    private fun map(): NurseMapRecord {
        val base = BurnoutMapSamples.record.latest!!
        return listOf(Triple(DayKey(2026, 11, 20), 56.0, MapCheck.QUICK), Triple(DayKey(2026, 11, 28), 54.0, MapCheck.FULL))
            .fold(NurseMapRecord()) { r, (day, score, check) ->
                r.adding(BurnoutMapSamples.profile, base.copy(date = day, cbiScore = score, percentile = 50.0, level = NurseMap.level(score, 50.0), check = check))
            }
    }

    private fun show(state: AccessState = AccessState.LAPSED) {
        val container = app.container
        val viewModel = AppViewModel(container, clock = { today })
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                YourShiftbloom(
                    viewModel, container.subscriptionManager, container.contentUpdater, container.appUpdates,
                    state, map(), today, onPersonalPaywall = {},
                )
            }
        }
    }

    private fun tap(text: String) = compose.onNodeWithText(text).performScrollTo().performClick()
    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo()
    private fun back() {
        compose.runOnUiThread { compose.activity.onBackPressedDispatcher.onBackPressed() }
        compose.waitForIdle()
    }

    @Test
    fun timeOffStoryAndSourcesOpenFromTheFreeSettings() {
        show()
        tap("Settings")
        tap("Time off")
        shown("From")
        shown("Save")
        back()
        tap("Why Shiftbloom exists")
        compose.onAllNodesWithText("Why Shiftbloom exists").onFirst().assertExists()
        back()
        tap("Sources")
        compose.onAllNodesWithText("Sources").onFirst().assertExists()
        back()
        // Back through Settings to the home.
        shown("Time off")
        back()
        shown("Your Shiftbloom")
    }

    @Test
    fun theMapResultsAreReadOnlyAndSeePlansClosesBack() {
        show()
        tap("Your history")
        tap("Burnout map")
        shown("Your score: 54 (Full check, Nov 28).")
        shown("It was 56 on your Quick check on Nov 20.")
        shown("Your score: 56 (Quick check, Nov 20).")
        tap("See plans")
        shown("Restore purchases")
        back()
        shown("Your score: 54 (Full check, Nov 28).")
        back()
        back()
        shown("Your Shiftbloom")
    }

    @Test
    fun aLicenseOpensItsDetailReadOnly() {
        runBlocking {
            app.container.nurseToolsRepository.update { NurseToolsRecord(credentials = listOf(Credential("rn", "RN license", today.adding(200), reminders = true))) }
        }
        show()
        tap("My license and certifications")
        compose.onNodeWithContentDescription("RN license", substring = true).performScrollTo().performClick()
        shown("Editing is part of a Shiftbloom plan.")
        compose.onNodeWithText("Renewed").assertDoesNotExist()
        compose.onNodeWithText("Delete").assertDoesNotExist()
        compose.onNodeWithText("Add CE hours").assertDoesNotExist()
        back()
        compose.onNodeWithContentDescription("RN license", substring = true).performScrollTo()
    }
}
