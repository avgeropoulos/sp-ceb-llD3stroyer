package com.burnoutguard.app.ui.screens

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.text.format.DateUtils
import android.text.format.DateFormat
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.width
import com.burnoutguard.app.AppEdition
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TimePicker
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import com.burnoutguard.app.AppLinks
import com.burnoutguard.app.BuildConfig
import com.burnoutguard.app.Feedback
import com.burnoutguard.app.R
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.content.ContentUpdater
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NavRow
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.SupportResources
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.components.UpdateBannerCard
import com.burnoutguard.app.updates.isTestBuild
import com.burnoutguard.app.ui.components.ValueRow
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.core.AnonymousWeeklyInsight
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.FounderProfile
import com.burnoutguard.core.ProfessionalField
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

/** "7:30 AM" or "07:30", following the phone's 12/24-hour setting. */
fun formatTime(context: Context, hour: Int, minute: Int): String {
    val pattern = if (DateFormat.is24HourFormat(context)) "HH:mm" else null
    val formatter = if (pattern != null) DateTimeFormatter.ofPattern(pattern) else DateTimeFormatter.ofLocalizedTime(FormatStyle.SHORT)
    return LocalTime.of(hour, minute).format(formatter)
}

/** A row showing a time, which opens a time picker. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TimeRow(hour: Int, minute: Int, onTimeChosen: (Int, Int) -> Unit) {
    val context = LocalContext.current
    var picking by rememberSaveable { mutableStateOf(false) }
    val shown = formatTime(context, hour, minute)
    val description = stringResource(R.string.change_time, shown)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clickable(role = Role.Button) { picking = true }
            .semantics(mergeDescendants = true) { contentDescription = description }
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(stringResource(R.string.time_label), modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
        Text(shown, color = Burnout.colors.accent, style = MaterialTheme.typography.bodyLarge)
    }
    if (picking) {
        val state = rememberTimePickerState(hour, minute, DateFormat.is24HourFormat(context))
        AlertDialog(
            onDismissRequest = { picking = false },
            title = { Text(stringResource(R.string.choose_time)) },
            text = { TimePicker(state) },
            confirmButton = {
                TextButton(onClick = {
                    picking = false
                    onTimeChosen(state.hour, state.minute)
                }) { Text(stringResource(R.string.ok)) }
            },
            dismissButton = { TextButton(onClick = { picking = false }) { Text(stringResource(R.string.cancel)) } },
        )
    }
}

fun openNotificationSettings(context: Context) {
    val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
    try {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
        Toast.makeText(context, R.string.settings_no_app, Toast.LENGTH_LONG).show()
    }
}

@Composable
fun SettingsScreen(
    settings: AppSettings,
    onSetReminderEnabled: (Boolean) -> Boolean,
    onSetReminderTime: (Int, Int) -> Unit,
    onSetWeeklyRecap: (Boolean) -> Boolean,
    onSetShareInsights: (Boolean) -> Unit,
    onOpenInsights: () -> Unit,
    onExport: (android.net.Uri) -> Unit,
    onDeleteAll: () -> Unit,
    onRestore: () -> Unit,
    subscriptionError: String?,
    onDismissSubscriptionError: () -> Unit,
    onOpenStory: () -> Unit,
    onOpenSources: () -> Unit,
    updates: UpdatesUiState = UpdatesUiState(),
    onCheckContent: () -> Unit = {},
    onCheckApp: () -> Unit = {},
    onUpdate: (UpdateBanner) -> Unit = {},
    onRestartForUpdate: () -> Unit = {},
    /** Shiftbloom opens Settings from the gear in each tab's header, as a pushed screen. */
    onBack: (() -> Unit)? = null,
    /** Shiftbloom's "Daily care goal" (docs/NURSE-PROGRESS.md): null hides the section. */
    careGoal: Int? = null,
    onSetCareGoal: (Int) -> Unit = {},
    streakReminder: Boolean = false,
    /** Returns false (and leaves it off) when notifications aren't allowed. */
    onSetStreakReminder: (Boolean) -> Boolean = { false },
    /** Shiftbloom's "Invite a nurse friend" (docs/SHIFTBLOOM-GROWTH.md part 3): null hides it. */
    onInvite: (() -> Unit)? = null,
    /** Shiftbloom's Simple mode switch (docs/SHIFTBLOOM-TRUST.md SB-10): null hides it. */
    simpleMode: Boolean? = null,
    onSetSimpleMode: (Boolean) -> Unit = {},
    /** Shiftbloom's Time off row (SB-10): null hides it. */
    onOpenTimeOff: (() -> Unit)? = null,
) {
    val context = LocalContext.current
    val nurse = AppEdition.isNurse
    var notificationsDenied by rememberSaveable { mutableStateOf(false) }
    var confirmingDelete by rememberSaveable { mutableStateOf(false) }
    var noEmailAppFor by rememberSaveable { mutableStateOf<String?>(null) }

    val requestForReminder = rememberNotificationPermissionRequest { allowed ->
        notificationsDenied = !(allowed && onSetReminderEnabled(true))
    }
    val requestForRecap = rememberNotificationPermissionRequest { allowed ->
        notificationsDenied = !(allowed && onSetWeeklyRecap(true))
    }
    val requestForStreak = rememberNotificationPermissionRequest { allowed ->
        notificationsDenied = !(allowed && onSetStreakReminder(true))
    }
    val exporter = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null) onExport(uri)
    }

    AppScreen(title = stringResource(R.string.tab_settings), onBack = onBack) {
        SectionTitle(stringResource(R.string.settings_reminders))
        BgCard(spacing = 4) {
            SwitchRow(stringResource(R.string.settings_daily_reminder), settings.reminderEnabled) { on ->
                if (on) requestForReminder() else onSetReminderEnabled(false)
            }
            if (settings.reminderEnabled) {
                TimeRow(settings.reminderHour, settings.reminderMinute, onSetReminderTime)
            }
            CardDivider()
            SwitchRow(stringResource(R.string.settings_weekly_recap), settings.weeklyRecapEnabled) { on ->
                if (on) requestForRecap() else onSetWeeklyRecap(false)
            }
            SecondaryText(
                // Shiftbloom (SB-06a): 18:00 in the phone's own clock format.
                if (nurse) stringResource(R.string.settings_weekly_recap_footer_nurse, formatTime(context, 18, 0)) else stringResource(R.string.settings_weekly_recap_footer),
                small = true,
            )
            if (notificationsDenied) {
                SecondaryText(stringResource(R.string.settings_notifications_off), Modifier.padding(top = 8.dp), small = true)
                LinkButton(stringResource(R.string.settings_open_notification_settings), { openNotificationSettings(context) })
            }
        }

        careGoal?.let { goal ->
            SectionTitle(stringResource(R.string.progress_goal_setting))
            CareGoalSettings(
                goal, onSetCareGoal, streakReminder, { on -> if (on) requestForStreak() else onSetStreakReminder(false) },
                simpleMode = simpleMode, onSimpleMode = onSetSimpleMode, onOpenTimeOff = onOpenTimeOff,
            )
        }

        SectionTitle(stringResource(R.string.settings_privacy))
        BgCard(spacing = 4) {
            SecondaryText(stringResource(R.string.settings_privacy_storage), small = true)
            if (nurse) {
                // SB-03: a promise that is literally true; purchases are the one network call it doesn't cover.
                SecondaryText(stringResource(R.string.settings_privacy_purchases_nurse), small = true)
            } else {
                SecondaryText(stringResource(R.string.privacy_downloads), small = true)
                SwitchRow(stringResource(R.string.settings_share_insights), settings.shareAnonymousInsights, onCheckedChange = onSetShareInsights)
                NavRow(stringResource(R.string.settings_what_would_be_shared), onOpenInsights)
            }
            NavRow(stringResource(R.string.settings_export), { exporter.launch(exportFileName()) })
            NavRow(stringResource(R.string.settings_delete), { confirmingDelete = true }, color = MaterialTheme.colorScheme.error)
            if (!nurse) SecondaryText(stringResource(R.string.settings_privacy_footer), Modifier.padding(top = 4.dp), small = true)
        }

        SectionTitle(stringResource(R.string.settings_subscription))
        BgCard(spacing = 4) {
            // Shiftbloom: Lifetime has no renewal date, so the row just says so.
            if (nurse && settings.lifetimeOwned) {
                ValueRow(stringResource(R.string.settings_plan_nurse), stringResource(R.string.settings_plan_lifetime_nurse), Modifier.padding(vertical = 12.dp))
            }
            NavRow(stringResource(R.string.settings_manage_subscription), {
                openUrl(context, AppLinks.manageSubscription(context.packageName, SubscriptionManager.PRODUCT_ID))
            }, trailing = R.drawable.ic_open_in_new)
            NavRow(stringResource(R.string.paywall_restore), onRestore)
            NavRow(stringResource(R.string.settings_redeem), { openUrl(context, AppLinks.REDEEM) }, trailing = R.drawable.ic_open_in_new)
            NavRow(stringResource(R.string.settings_terms), { openUrl(context, AppLinks.TERMS) }, trailing = R.drawable.ic_open_in_new)
            NavRow(stringResource(R.string.settings_privacy_policy), { openUrl(context, AppLinks.PRIVACY) }, trailing = R.drawable.ic_open_in_new)
        }

        if (onInvite != null) {
            BgCard(spacing = 0) { InviteFriendRow(onInvite) }
        }

        BgCard(spacing = 4) {
            val subject = stringResource(R.string.settings_team_subject)
            NavRow(stringResource(R.string.settings_team), { emailTeam(context, subject) })
            if (nurse) {
                TeamFooterNurse { emailTeam(context, subject, AppLinks.SUPPORT_EMAIL) }
            } else {
                SecondaryText(stringResource(R.string.settings_team_footer), small = true)
            }
        }

        SectionTitle(stringResource(R.string.settings_about))
        BgCard {
            Column {
                NavRow(stringResource(R.string.settings_our_story), onOpenStory)
                NavRow(stringResource(R.string.settings_sources), onOpenSources)
                NavRow(stringResource(R.string.settings_feedback), { if (!sendFeedback(context)) noEmailAppFor = Feedback.address })
            }
            SecondaryText(stringResource(R.string.store_disclaimer), small = true)
            SecondaryText(stringResource(R.string.consult_professional), small = true)
            SupportResources()
        }

        BgCard(spacing = 4) {
            UpdateRows(updates, onCheckContent, onCheckApp, onUpdate, onRestartForUpdate)
        }
    }

    if (confirmingDelete) {
        AlertDialog(
            onDismissRequest = { confirmingDelete = false },
            text = { Text(stringResource(R.string.settings_delete_confirm)) },
            confirmButton = {
                TextButton(onClick = {
                    confirmingDelete = false
                    onDeleteAll()
                }) { Text(stringResource(R.string.settings_delete), color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = { TextButton(onClick = { confirmingDelete = false }) { Text(stringResource(R.string.cancel)) } },
        )
    }
    noEmailAppFor?.let { address ->
        AlertDialog(
            onDismissRequest = { noEmailAppFor = null },
            text = { SelectionContainer { Text(stringResource(R.string.feedback_no_email_app, address)) } },
            confirmButton = { TextButton(onClick = { noEmailAppFor = null }) { Text(stringResource(R.string.ok)) } },
        )
    }
    if (subscriptionError != null) {
        AlertDialog(
            onDismissRequest = onDismissSubscriptionError,
            title = { Text(stringResource(R.string.subscription_alert_title)) },
            text = { Text(subscriptionError) },
            confirmButton = { TextButton(onClick = onDismissSubscriptionError) { Text(stringResource(R.string.ok)) } },
        )
    }
}

/** What Settings > About shows about content and app updates. */
data class UpdatesUiState(
    val contentVersion: Long = ContentLibrary.current.version,
    /** Epoch millis of the last completed check, or null. */
    val contentChecked: Long? = null,
    val checkingContent: Boolean = false,
    val contentResult: ContentUpdater.Result? = null,
    val appVersion: String = BuildConfig.VERSION_NAME,
    val appBanner: UpdateBanner = UpdateBanner.None,
    val checkingApp: Boolean = false,
    val appChecked: Boolean = false,
)

@Composable
private fun UpdateRows(
    state: UpdatesUiState,
    onCheckContent: () -> Unit,
    onCheckApp: () -> Unit,
    onUpdate: (UpdateBanner) -> Unit,
    onRestartForUpdate: () -> Unit,
) {
    ValueRow(stringResource(R.string.settings_content_version), state.contentVersion.toString())
    val checked = state.contentChecked
    SecondaryText(
        if (checked == null) {
            stringResource(R.string.settings_content_never_checked)
        } else {
            val shown = DateUtils.getRelativeTimeSpanString(checked, System.currentTimeMillis(), 0L).toString()
            stringResource(R.string.settings_content_checked, shown)
        },
        small = true,
    )
    if (state.checkingContent) {
        SecondaryText(stringResource(R.string.settings_checking), Modifier.padding(vertical = 12.dp), small = true)
    } else {
        LinkButton(stringResource(R.string.settings_check_updates), onCheckContent)
    }
    val message = when (state.contentResult) {
        ContentUpdater.Result.UPDATED -> R.string.settings_content_updated
        ContentUpdater.Result.UP_TO_DATE -> R.string.settings_content_latest
        ContentUpdater.Result.FAILED -> R.string.settings_content_failed
        null -> null
    }
    if (message != null && !state.checkingContent) SecondaryText(stringResource(message), small = true)

    CardDivider()
    Text(stringResource(R.string.settings_app_version, state.appVersion), style = MaterialTheme.typography.bodyMedium)
    if (BuildConfig.TEST_UPDATES_URL.isNotBlank()) {
        Text(stringResource(R.string.settings_test_build, BuildConfig.VERSION_CODE), style = MaterialTheme.typography.bodySmall)
    }
    if (state.checkingApp) {
        SecondaryText(stringResource(R.string.settings_checking), Modifier.padding(vertical = 12.dp), small = true)
    } else {
        LinkButton(stringResource(R.string.settings_check_app_update), onCheckApp)
    }
    if (state.appBanner.isTestBuild) {
        // Test builds: the Update button is in the banner at the top of the screen.
        SecondaryText(stringResource(R.string.settings_test_update_at_top), small = true)
    } else if (state.appBanner != UpdateBanner.None) {
        UpdateBannerCard(state.appBanner, onUpdate, onRestartForUpdate)
    } else if (state.appChecked && !state.checkingApp) {
        SecondaryText(stringResource(R.string.settings_app_latest), small = true)
    }
}

/** Opens an email app with the feedback email. False when the phone has none. */
private fun sendFeedback(context: Context): Boolean = try {
    context.startActivity(Feedback.intent())
    true
} catch (_: ActivityNotFoundException) {
    false
}

/** The export's file name: "shiftbloom-export.json" in Shiftbloom. */
fun exportFileName(): String = if (AppEdition.isNurse) "shiftbloom-export.json" else "burnout-guard-export.json"

/** SB-03: "Want this for your unit? Email us.", with "Email us." (period included) a link to the support inbox. */
@Composable
private fun TeamFooterNurse(onEmail: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        SecondaryText(stringResource(R.string.settings_team_footer), small = true)
        Spacer(Modifier.width(4.dp))
        LinkButton(stringResource(R.string.settings_team_email_nurse), onEmail)
    }
}

private fun emailTeam(context: Context, subject: String, address: String = AppLinks.TEAMS_EMAIL) {
    val intent = Intent(Intent.ACTION_SENDTO, "mailto:".toUri())
        .putExtra(Intent.EXTRA_EMAIL, arrayOf(address))
        .putExtra(Intent.EXTRA_SUBJECT, subject)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    try {
        context.startActivity(intent)
    } catch (_: ActivityNotFoundException) {
        Toast.makeText(context, R.string.settings_no_app, Toast.LENGTH_LONG).show()
    }
}

/** Shows the exact weekly summary that opting in would share. */
@Composable
fun InsightsPreviewScreen(
    settings: AppSettings,
    insight: AnonymousWeeklyInsight?,
    onSetField: (String) -> Unit,
    onBack: () -> Unit,
) {
    AppScreen(title = stringResource(R.string.insights_title), onBack = onBack) {
        BgCard { Text(stringResource(R.string.insights_intro), style = MaterialTheme.typography.bodyMedium) }

        SectionTitle(stringResource(R.string.insights_field_title))
        BgCard(spacing = 0, modifier = Modifier.selectableGroup()) {
            val options = listOf("" to stringResource(R.string.insights_prefer_not)) +
                ProfessionalField.entries.map { it.rawValue to it.rawValue }
            options.forEach { (value, label) ->
                Row(
                    Modifier
                        .fillMaxWidth()
                        .heightIn(min = 48.dp)
                        .selectable(settings.professionalField == value, role = Role.RadioButton) { onSetField(value) },
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    RadioButton(selected = settings.professionalField == value, onClick = null)
                    Text(label, modifier = Modifier.padding(start = 12.dp), style = MaterialTheme.typography.bodyLarge)
                }
            }
        }

        SectionTitle(stringResource(R.string.insights_summary_title))
        BgCard(spacing = 10) {
            if (insight != null) {
                ValueRow(stringResource(R.string.insights_week), insight.week)
                ValueRow(stringResource(R.string.insights_field), insight.field ?: stringResource(R.string.insights_not_shared))
                ValueRow(stringResource(R.string.insights_check_ins), insight.checkInRange)
                ValueRow(stringResource(R.string.trends_average_sleep), insight.averageSleep.toString())
                ValueRow(stringResource(R.string.trends_average_energy), insight.averageEnergy.toString())
                ValueRow(stringResource(R.string.trends_average_mood), insight.averageMood.toString())
                ValueRow(stringResource(R.string.trends_downtime_days), insight.downtimeRange)
            } else {
                SecondaryText(stringResource(R.string.insights_nothing_yet))
            }
        }
        SecondaryText(
            stringResource(if (settings.shareAnonymousInsights) R.string.insights_on else R.string.insights_off),
            small = true,
        )
    }
}

@Composable
fun FounderStoryScreen(onBack: () -> Unit) {
    AppScreen(title = stringResource(R.string.settings_our_story), onBack = onBack) {
        FounderProfile.story.forEach { screen ->
            Text(screen.title, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
            screen.paragraphs.forEach { Text(it, style = MaterialTheme.typography.bodyLarge) }
        }
        Text(
            FounderProfile.byline,
            color = Burnout.colors.accent,
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.SemiBold,
        )
    }
}
