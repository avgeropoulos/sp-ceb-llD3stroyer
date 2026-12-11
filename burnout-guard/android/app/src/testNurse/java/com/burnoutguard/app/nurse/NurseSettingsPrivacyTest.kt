package com.burnoutguard.app.nurse

import android.content.Context
import android.provider.Settings
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.AppLinks
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import java.util.Locale
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** docs/SHIFTBLOOM-TRUST.md SB-03: no insights setting, and a privacy promise that is literally true. */
@RunWith(AndroidJUnit4::class)
class NurseSettingsPrivacyTest {
    @get:Rule
    val compose = createComposeRule()

    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Before
    fun setUp() {
        Locale.setDefault(Locale.US)
        Settings.System.putString(context.contentResolver, Settings.System.TIME_12_24, "12")
    }

    private fun settings(shareInsights: Boolean = true, lifetime: Boolean = false) = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            SettingsScreen(
                // An old stored "on" is ignored: there is no switch to show it.
                settings = AppSettings(hasOnboarded = true, shareAnonymousInsights = shareInsights, weeklyRecapEnabled = true, lifetimeOwned = lifetime),
                onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> }, onSetWeeklyRecap = { true },
                onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {}, onRestore = {},
                subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
            )
        }
    }

    private fun shown(text: String) = compose.onNodeWithText(text).performScrollTo()

    @Test
    fun thePlanRowSaysLifetimeWhenItIsOwned() {
        settings(lifetime = true)
        shown("Plan")
        shown("Lifetime")
        // The subscription links stay (a subscription bought before still renews until cancelled).
        shown("Manage subscription")
        shown("Restore purchases")
    }

    @Test
    fun noPlanRowWithoutLifetime() {
        settings()
        compose.onNodeWithText("Lifetime").assertDoesNotExist()
    }

    @Test
    fun settingsHasNoInsightsSwitchAndThePromiseIsTrue() {
        settings()
        compose.onNodeWithText("Share anonymous insights").assertDoesNotExist()
        compose.onNodeWithText("What would be shared").assertDoesNotExist()
        compose.onNodeWithText("Anonymous insights are optional", substring = true).assertDoesNotExist()
        shown("The app only downloads updated research content and checks for updates. Nothing you enter is sent.")
        shown("Purchases go through Google Play.")
        // Export and Delete stay.
        shown("Export my data")
        shown("Delete all my data")
    }

    @Test
    fun theTeamFooterAsksAndLinksToEmail() {
        settings()
        shown("Bring Shiftbloom to your team")
        // The spec's sentence, "Want this for your unit? Email us.", with its closing period.
        shown("Want this for your unit?")
        shown("Email us.")
        compose.onNodeWithText("Team plans are being set up", substring = true).assertDoesNotExist()
        compose.onNodeWithText("group summaries", substring = true).assertDoesNotExist()
        assertTrue(AppLinks.SUPPORT_EMAIL.contains("@"))
    }

    @Test
    fun noNodeAnywhereOnSettingsMentionsInsights() {
        settings()
        val nodes = compose.onAllNodes(SemanticsMatcher.keyIsDefined(SemanticsProperties.Text)).fetchSemanticsNodes()
        val texts = nodes.flatMap { node -> node.config[SemanticsProperties.Text].map { it.text } }
        assertTrue(texts.none { it.contains("insights", ignoreCase = true) && it.contains("anonymous", ignoreCase = true) })
    }
}
