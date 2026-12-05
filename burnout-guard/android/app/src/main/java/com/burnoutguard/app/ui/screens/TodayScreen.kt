package com.burnoutguard.app.ui.screens

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SupportResources
import com.burnoutguard.app.ui.components.UpdateBannerCard
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.longHeading
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.ShiftType
import java.time.LocalTime
import java.time.ZonedDateTime
import java.util.Date
import java.util.TimeZone

/**
 * Returns a function that asks for the notification permission when Android
 * needs it (13 and later), then reports whether notifications can be shown.
 */
@Composable
fun rememberNotificationPermissionRequest(onResult: (Boolean) -> Unit): () -> Unit {
    val context = LocalContext.current
    val latest by rememberUpdatedState(onResult)
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        latest(granted && Notifications.canPost(context))
    }
    return remember(context) {
        {
            val needsAsking = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            if (needsAsking) launcher.launch(Manifest.permission.POST_NOTIFICATIONS) else latest(Notifications.canPost(context))
        }
    }
}

@Composable
fun TodayScreen(
    today: DayKey,
    checkIn: CheckIn?,
    nudge: Nudge?,
    streak: Int,
    outlook: Outlook,
    errorMessage: String?,
    onDismissError: () -> Unit,
    onStartCheckIn: () -> Unit,
    onStartBreathing: () -> Unit,
    onScheduleLunch: () -> Boolean,
    /** Nurse Burnout Guard's "Remind me in 4 hours": when it will fire, or null if it couldn't be set. */
    onScheduleBreak: () -> ZonedDateTime? = { null },
    updateBanner: UpdateBanner = UpdateBanner.None,
    onUpdate: (UpdateBanner) -> Unit = {},
    onRestartForUpdate: () -> Unit = {},
    /** Opens one of the Unwind games. */
    onOpenUnwind: (UnwindGame) -> Unit = {},
    /** The "Unwind for a minute" card: Nurse Burnout Guard only (docs/PRODUCT-nurse.md "Unwind"). */
    showUnwind: Boolean = AppEdition.isNurse,
    /** The shift in the latest check-in, for Nurse Burnout Guard's header art. */
    latestShift: ShiftType? = checkIn?.shift,
    /** The hour of the day now (0 to 23), for Nurse Burnout Guard's header art. */
    hour: Int = LocalTime.now().hour,
    /** The burnout map card: Nurse Burnout Guard only (docs/NURSE-MAP.md §5). */
    showBurnoutMap: Boolean = AppEdition.isNurse,
    burnoutMap: NurseMapRecord = NurseMapRecord(),
    onOpenBurnoutMap: () -> Unit = {},
    onRetakeBurnoutMap: () -> Unit = {},
    /** Opens "What the research shows" from the finding-of-the-day card (nurse app only). */
    onOpenResearch: () -> Unit = {},
    /** Opens "What helps" (docs/NURSE-MAP.md §10) from its card below the map card (nurse app only). */
    onOpenWhatHelps: () -> Unit = {},
    /** "Plan sleep around your next shift" (docs/NURSE-HOOK.md part 3), under the map card: nurse app only. */
    showShiftSleep: Boolean = AppEdition.isNurse,
    onOpenShiftSleep: () -> Unit = {},
) {
    AppScreen(title = stringResource(R.string.tab_today)) {
        UpdateBannerCard(updateBanner, onUpdate, onRestartForUpdate)
        // Nurse Burnout Guard only; nothing in Burnout Guard.
        NurseIllustration(todayIllustration(latestShift, hour), maxHeight = 140.dp)
        SecondaryText(today.longHeading())

        if (checkIn != null) {
            if (nudge != null) NudgeCard(nudge, onStartBreathing, onScheduleLunch, onScheduleBreak)
            TodaySummary(checkIn, onEdit = onStartCheckIn)
        } else {
            CheckInPrompt(onStartCheckIn)
        }

        // Below the nudge or the check-in prompt, above the streak line.
        if (showUnwind) UnwindCard(onOpenUnwind)
        if (showBurnoutMap) {
            BurnoutMapCard(burnoutMap.latest, burnoutMap.retakeDue(today), onOpenBurnoutMap, onRetakeBurnoutMap)
            if (showShiftSleep) ShiftSleepCard(onOpenShiftSleep)
            WhatHelpsCard(burnoutMap, onOpenWhatHelps)
            FindingOfTheDayCard(today, onOpenResearch)
        }

        if (streak > 1) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                DecorativeIcon(R.drawable.ic_calendar, Modifier.size(18.dp), tint = Burnout.colors.secondaryText)
                SecondaryText(
                    pluralStringResource(R.plurals.today_streak, streak, streak),
                    Modifier.padding(start = 8.dp),
                )
            }
        }

        // Only while the outlook is waiting on more check-ins (not when it is merely out of date).
        if ((outlook is Outlook.NeedMoreData || outlook is Outlook.NeedRecentData) && outlook.remaining > 0) {
            SecondaryText(pluralStringResource(R.plurals.today_outlook_remaining, outlook.remaining, outlook.remaining))
        }

        WellnessDisclaimer(Modifier.padding(top = 8.dp))
    }

    if (errorMessage != null) {
        AlertDialog(
            onDismissRequest = onDismissError,
            title = { Text(stringResource(R.string.something_went_wrong)) },
            text = { Text(errorMessage) },
            confirmButton = { TextButton(onClick = onDismissError) { Text(stringResource(R.string.ok)) } },
        )
    }
}

/** The night-shift art after a night shift or in the evening and night (19:00 to 06:59), otherwise the welcome art. */
fun todayIllustration(latestShift: ShiftType?, hour: Int): Illustration =
    if (latestShift == ShiftType.NIGHT || hour >= 19 || hour < 7) Illustration.NIGHT_SHIFT else Illustration.WELCOME

@Composable
private fun CheckInPrompt(onStart: () -> Unit) {
    BgCard(spacing = 14) {
        Text(
            stringResource(R.string.today_good_morning),
            style = MaterialTheme.typography.headlineSmall,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        SecondaryText(stringResource(R.string.today_prompt_body))
        PrimaryButton(stringResource(R.string.today_start_check_in), onStart)
    }
}

@Composable
private fun TodaySummary(checkIn: CheckIn, onEdit: () -> Unit) {
    BgCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                stringResource(R.string.today_this_morning),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f).semantics { heading() },
            )
            val editDescription = stringResource(R.string.today_edit_cd)
            LinkButton(
                stringResource(R.string.today_edit),
                onEdit,
                Modifier.semantics { contentDescription = editDescription },
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            ScoreTile(stringResource(R.string.today_sleep), checkIn.sleep, Modifier.weight(1f))
            ScoreTile(stringResource(R.string.today_energy), checkIn.energy, Modifier.weight(1f))
            ScoreTile(stringResource(R.string.today_mood), checkIn.mood, Modifier.weight(1f))
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_leaf, Modifier.size(18.dp), tint = Burnout.colors.secondaryText)
            SecondaryText(
                stringResource(if (checkIn.hadDowntime) R.string.today_had_downtime else R.string.today_no_downtime),
                Modifier.padding(start = 8.dp),
            )
        }
        if (checkIn.bodySignals.isNotEmpty()) {
            SecondaryText(
                BodySignal.entries.filter { it in checkIn.bodySignals }.joinToString(" · ") { it.label },
            )
        }
    }
}

@Composable
private fun ScoreTile(label: String, value: Int, modifier: Modifier = Modifier) {
    val description = stringResource(R.string.today_score_cd, label, value)
    Column(
        modifier
            .background(Burnout.colors.background, RoundedCornerShape(12.dp))
            .padding(vertical = 10.dp, horizontal = 4.dp)
            .clearAndSetSemantics { contentDescription = description },
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text("$value", style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.SemiBold)
        SecondaryText(label, small = true)
    }
}

/** The day's single nudge. */
@Composable
fun NudgeCard(
    nudge: Nudge,
    onStartBreathing: () -> Unit,
    onScheduleLunch: () -> Boolean,
    onScheduleBreak: () -> ZonedDateTime? = { null },
) {
    val context = LocalContext.current
    var lunchStatus by rememberSaveable(nudge.id) { mutableStateOfNullableString() }
    val setStatus: (Boolean) -> Unit = { scheduled ->
        lunchStatus = if (scheduled) LUNCH_SET else LUNCH_FAILED
    }
    val requestPermission = rememberNotificationPermissionRequest { allowed ->
        setStatus(allowed && onScheduleLunch())
    }
    // The break reminder's time as shown ("3:45 PM"), or BREAK_FAILED.
    var breakStatus by rememberSaveable(nudge.id) { mutableStateOfNullableString() }
    val requestBreakPermission = rememberNotificationPermissionRequest { allowed ->
        val time = if (allowed) onScheduleBreak() else null
        breakStatus = time?.let { reminderTimeText(context, it) } ?: BREAK_FAILED
    }

    BgCard {
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(16.dp), tint = Burnout.colors.warm)
            Text(
                stringResource(R.string.nudge_label),
                color = Burnout.colors.warm,
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.padding(start = 6.dp),
            )
        }
        Text(
            nudge.title,
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        Text(nudge.body, style = MaterialTheme.typography.bodyLarge)
        SecondaryText(nudge.reason, small = true)

        when (nudge.action) {
            NudgeAction.BREATHING -> PrimaryButton(stringResource(R.string.nudge_start_breathing), onStartBreathing)
            NudgeAction.LUNCH_REMINDER -> {
                val status = lunchStatus
                if (status != null) {
                    Text(
                        stringResource(if (status == LUNCH_SET) R.string.nudge_lunch_set else R.string.nudge_lunch_failed),
                        color = Burnout.colors.accent,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                } else {
                    PrimaryButton(stringResource(R.string.nudge_remind_lunch), requestPermission)
                }
            }
            NudgeAction.PLAN_TIME_OFF -> Text(
                stringResource(R.string.nudge_time_off),
                color = Burnout.colors.accent,
                style = MaterialTheme.typography.bodyMedium,
            )
            // Nurse Burnout Guard: shifts aren't 9 to 5, so the reminder is 4 hours from now.
            NudgeAction.BREAK_REMINDER -> {
                val status = breakStatus
                if (status != null) {
                    Text(
                        if (status == BREAK_FAILED) stringResource(R.string.nudge_break_failed)
                        else stringResource(R.string.nudge_break_set, status),
                        color = Burnout.colors.accent,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                } else {
                    PrimaryButton(stringResource(R.string.nudge_remind_break), requestBreakPermission)
                }
            }
            NudgeAction.NONE -> Unit
        }

        if (nudge.showsSupport) {
            CardDivider()
            SupportResources(Modifier.fillMaxWidth())
        }
    }
}

private const val LUNCH_SET = "set"
private const val LUNCH_FAILED = "failed"
private const val BREAK_FAILED = "failed"

/** A reminder time in the phone's own 12- or 24-hour style, for example "3:45 PM" or "15:45". */
fun reminderTimeText(context: Context, time: ZonedDateTime): String =
    android.text.format.DateFormat.getTimeFormat(context).apply { timeZone = TimeZone.getTimeZone(time.zone) }
        .format(Date.from(time.toInstant()))

private fun mutableStateOfNullableString() = androidx.compose.runtime.mutableStateOf<String?>(null)
