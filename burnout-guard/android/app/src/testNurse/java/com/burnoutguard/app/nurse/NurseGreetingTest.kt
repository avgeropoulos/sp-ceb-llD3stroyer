package com.burnoutguard.app.nurse

import android.content.Context
import android.provider.Settings
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.performScrollTo
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.R
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.screens.NudgeCard
import com.burnoutguard.app.ui.screens.SettingsScreen
import com.burnoutguard.app.ui.screens.TodayScreen
import com.burnoutguard.app.ui.screens.formatTime
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.Outlook
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** docs/SHIFTBLOOM-TRUST.md SB-06a: a neutral greeting, and times in the phone's own clock format. */
@RunWith(AndroidJUnit4::class)
class NurseGreetingTest {
    @get:Rule
    val compose = createComposeRule()

    private val context: Context get() = ApplicationProvider.getApplicationContext()

    @Before
    fun english() {
        Locale.setDefault(Locale.US)
    }

    private fun clock(hours24: Boolean) =
        Settings.System.putString(context.contentResolver, Settings.System.TIME_12_24, if (hours24) "24" else "12")

    /** Text with the no-break spaces Java puts between a time and AM or PM shown as plain spaces. */
    private fun plain(text: String) = text.replace(' ', ' ').replace(' ', ' ')

    private fun hasPlainText(text: String) = SemanticsMatcher("text is \"$text\"") { node ->
        node.config.getOrNull(SemanticsProperties.Text)?.any { plain(it.text) == text } == true
    }

    private fun shown(text: String) = compose.onNode(hasPlainText(text)).performScrollTo()

    @Test
    fun todaySaysHelloAtAnyHour() {
        var hour by mutableIntStateOf(7)
        compose.setContent {
            BurnoutGuardTheme(darkTheme = false) {
                TodayScreen(
                    today = DayKey(2026, 12, 11), checkIn = null, nudge = null, streak = 0, outlook = Outlook.NeedMoreData(0, 14, 14),
                    errorMessage = null, onDismissError = {}, onStartCheckIn = {}, onStartBreathing = {}, onScheduleLunch = { false },
                    hour = hour,
                )
            }
        }
        for (h in listOf(7, 13, 20)) {
            hour = h
            compose.waitForIdle()
            compose.onAllNodes(androidx.compose.ui.test.hasText("Hello") and androidx.compose.ui.test.isHeading()).onFirst().assertExists()
            for (old in listOf("Good morning", "Good afternoon", "Good evening")) compose.onNodeWithText(old).assertDoesNotExist()
        }
    }

    @Test
    fun theWidgetSaysHello() {
        assertEquals("Hello", context.getString(R.string.widget_good_morning))
    }

    private val lunch = Nudge("lunch", "Take a real lunch", "Body", "Reason", NudgeAction.LUNCH_REMINDER)

    private fun nudgeAndSettings() = compose.setContent {
        BurnoutGuardTheme(darkTheme = false) {
            androidx.compose.foundation.layout.Column {
                NudgeCard(lunch, onStartBreathing = {}, onScheduleLunch = { false })
                SettingsScreen(
                    settings = AppSettings(hasOnboarded = true, weeklyRecapEnabled = true),
                    onSetReminderEnabled = { true }, onSetReminderTime = { _, _ -> }, onSetWeeklyRecap = { true },
                    onSetShareInsights = {}, onOpenInsights = {}, onExport = {}, onDeleteAll = {}, onRestore = {},
                    subscriptionError = null, onDismissSubscriptionError = {}, onOpenStory = {}, onOpenSources = {},
                )
            }
        }
    }

    @Test
    fun aTwentyFourHourPhoneGets24HourTimes() {
        clock(hours24 = true)
        nudgeAndSettings()
        compose.onNode(hasPlainText("Remind me at 12:30")).assertExists()
        shown("A note on Sundays at 18:00 to look back at your week in Trends.")
        assertEquals("At 09:00, 90, 30 and 7 days before.", context.getString(R.string.cred_reminders_line_nurse, formatTime(context, 9, 0)))
    }

    @Test
    fun aTwelveHourPhoneGets12HourTimes() {
        clock(hours24 = false)
        nudgeAndSettings()
        compose.onNode(hasPlainText("Remind me at 12:30 PM")).assertExists()
        shown("A note on Sundays at 6:00 PM to look back at your week in Trends.")
        assertEquals("At 9:00 AM, 90, 30 and 7 days before.", plain(context.getString(R.string.cred_reminders_line_nurse, formatTime(context, 9, 0))))
        assertEquals("Reminder set for 12:30 PM.", plain(context.getString(R.string.nudge_lunch_set_nurse, formatTime(context, 12, 30))))
        assertEquals(
            "Couldn't set a reminder. It may be past 12:30 PM, or notifications are turned off.",
            plain(context.getString(R.string.nudge_lunch_failed_nurse, formatTime(context, 12, 30))),
        )
    }
}
