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
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.core.TimeOffRange
import com.burnoutguard.app.ui.shortDate
import androidx.compose.ui.text.style.TextAlign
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
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.NurseTabScreen
import com.burnoutguard.app.ui.components.SectionTile
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.FirstWeek
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.PlanStep
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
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
import com.burnoutguard.core.ThreeGoodThings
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
    /** Shiftbloom's "Remind me in 4 hours": when it will fire, or null if it couldn't be set. */
    onScheduleBreak: () -> ZonedDateTime? = { null },
    updateBanner: UpdateBanner = UpdateBanner.None,
    onUpdate: (UpdateBanner) -> Unit = {},
    onRestartForUpdate: () -> Unit = {},
    /** The shift in the latest check-in, for the header art. */
    latestShift: ShiftType? = checkIn?.shift,
    /** The hour of the day now (0 to 23), for Shiftbloom's greeting. */
    hour: Int = LocalTime.now().hour,
    /** Shiftbloom's short Today (docs/NURSE-NAV.md §2): header, next step and quick tiles. */
    nurse: Boolean = AppEdition.isNurse,
    burnoutMap: NurseMapRecord = NurseMapRecord(),
    /** Opens the full burnout map. */
    onOpenBurnoutMap: () -> Unit = {},
    /** Opens the map questions. */
    onRetakeBurnoutMap: () -> Unit = {},
    /** Opens "What the research shows" from the finding-of-the-day card (nurse app only). */
    onOpenResearch: () -> Unit = {},
    /** "Your next step": opens a plan step, as the plan row does. */
    onOpenStep: (PlanStep) -> Unit = {},
    /** Switches to the My plan tab. */
    onOpenMyPlan: () -> Unit = {},
    /** The Unwind tile: the three games. */
    onOpenUnwind: () -> Unit = {},
    /** The Sleep plan tile: switches to the Sleep tab. */
    onOpenSleep: () -> Unit = {},
    /** The gear in the header. */
    onOpenSettings: () -> Unit = {},
    /** Shiftbloom: whether tonight's three good things are saved (null: no row at all). */
    goodThingsDone: Boolean? = null,
    /** The row's "Write": opens the entry. */
    onWriteGoodThings: () -> Unit = {},
    /** Shiftbloom's "After a hard shift" (docs/NURSE-TOOLS.md part 3), free for everyone: null hides the row. */
    onOpenHardShift: (() -> Unit)? = null,
    /** The day after a saved hard-shift entry, until "I'm OK". */
    showHardShiftCard: Boolean = false,
    onHardShiftOk: () -> Unit = {},
    /** Shiftbloom's one-time "New milestone" row (docs/NURSE-CALENDAR.md part 3): null hides it. */
    newMilestone: com.burnoutguard.core.Milestone? = null,
    onOpenMilestone: () -> Unit = {},
    onMilestoneShown: () -> Unit = {},
    /** Shiftbloom's care points (docs/NURSE-PROGRESS.md §3), for subscribers: null hides the strip. */
    progress: com.burnoutguard.core.CareProgress? = null,
    onOpenProgress: () -> Unit = {},
    /** The day a shield kept the streak going, shown once as a quiet row: null hides it. */
    shieldUsedOn: DayKey? = null,
    onShieldRowShown: () -> Unit = {},
    /**
     * Shiftbloom (docs/SHIFTBLOOM-FIRST-WEEK.md A.4): the one-time "Same time tomorrow?" card,
     * shown once today's check-in is saved. [onAnswerReminder] gets "Remind me" (true, with the
     * time, permission already asked) or "Not now" (false) and returns false when it couldn't be set.
     */
    offerReminder: Boolean = false,
    onAnswerReminder: (remind: Boolean, hour: Int, minute: Int) -> Boolean = { _, _, _ -> true },
    /** B.5: My shifts has a shift ahead (or under way), so the break nudge's reminder is 4 hours into it. */
    breakIntoShift: Boolean = false,
    /** B.6: a roster shift is under way, so "Three good things tonight?" waits. */
    shiftInProgress: Boolean = false,
    /** D.13 and SB-15: "Reset for 1 minute" under Your next step. */
    onOpenOneMinuteBreathing: () -> Unit = onStartBreathing,
    /** SB-10: Simple mode hides the progress strip and the streak's shield row. */
    simpleMode: Boolean = false,
    /** SB-10: the Time off range today falls in, for its line; null hides it. */
    timeOff: TimeOffRange? = null,
) {
    if (nurse) {
        NurseToday(
            today, checkIn, nudge, onStartCheckIn, onStartBreathing, onScheduleLunch, onScheduleBreak,
            updateBanner, onUpdate, onRestartForUpdate, hour, burnoutMap, onOpenBurnoutMap, onRetakeBurnoutMap,
            onOpenResearch, onOpenStep, onOpenMyPlan, onOpenUnwind, onOpenSleep, onOpenSettings,
            goodThingsDone, onWriteGoodThings, onOpenHardShift, showHardShiftCard, onHardShiftOk,
            newMilestone, onOpenMilestone, onMilestoneShown, progress, onOpenProgress, shieldUsedOn, onShieldRowShown,
            offerReminder, onAnswerReminder, breakIntoShift, shiftInProgress, onOpenOneMinuteBreathing,
            simpleMode, timeOff,
        )
    } else {
        AppScreen(title = stringResource(R.string.tab_today)) {
            UpdateBannerCard(updateBanner, onUpdate, onRestartForUpdate)
            // Shiftbloom only; nothing in Burnout Guard.
            NurseIllustration(todayIllustration(latestShift, hour), maxHeight = 140.dp)
            SecondaryText(today.longHeading())

            if (checkIn != null) {
                if (nudge != null) NudgeCard(nudge, onStartBreathing, onScheduleLunch, onScheduleBreak)
                TodaySummary(checkIn, onEdit = onStartCheckIn)
            } else {
                CheckInPrompt(onStartCheckIn)
            }

            StreakLine(streak)

            // Only while the outlook is waiting on more check-ins (not when it is merely out of date).
            OutlookRemaining(outlook)

            WellnessDisclaimer(Modifier.padding(top = 8.dp))
        }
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

@Composable
private fun StreakLine(streak: Int) {
    if (streak > 1) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_calendar, Modifier.size(18.dp), tint = Burnout.colors.secondaryText)
            SecondaryText(
                pluralStringResource(R.plurals.today_streak, streak, streak),
                Modifier.padding(start = 8.dp),
            )
        }
    }
}

@Composable
private fun OutlookRemaining(outlook: Outlook) {
    if ((outlook is Outlook.NeedMoreData || outlook is Outlook.NeedRecentData) && outlook.remaining > 0) {
        SecondaryText(pluralStringResource(R.plurals.today_outlook_remaining, outlook.remaining, outlook.remaining))
    }
}

/**
 * "Good morning" (5:00 to 11:59), "Good afternoon" (12:00 to 16:59), otherwise "Good evening".
 * Shiftbloom says "Hello" at any hour (docs/SHIFTBLOOM-TRUST.md SB-06a): a nurse waking at 15:00
 * for a night shift is not having her afternoon.
 */
fun greeting(hour: Int, nurse: Boolean = AppEdition.isNurse): Int = if (nurse) R.string.today_good_morning else when (hour) {
    in 5..11 -> R.string.header_good_morning
    in 12..16 -> R.string.header_good_afternoon
    else -> R.string.header_good_evening
}

/**
 * Shiftbloom's Today: the check-in, then "Hard shift?", then one next step (today's nudge, or
 * Your next step when there is none), four quick tiles and the finding of the day. The care
 * streak is on the progress strip; everything else lives in its own tab
 * (docs/SHIFTBLOOM-FIRST-WEEK.md C.10, D.12).
 */
@Composable
private fun NurseToday(
    today: DayKey,
    checkIn: CheckIn?,
    nudge: Nudge?,
    onStartCheckIn: () -> Unit,
    onStartBreathing: () -> Unit,
    onScheduleLunch: () -> Boolean,
    onScheduleBreak: () -> ZonedDateTime?,
    updateBanner: UpdateBanner,
    onUpdate: (UpdateBanner) -> Unit,
    onRestartForUpdate: () -> Unit,
    hour: Int,
    burnoutMap: NurseMapRecord,
    onOpenBurnoutMap: () -> Unit,
    onOpenQuestions: () -> Unit,
    onOpenResearch: () -> Unit,
    onOpenStep: (PlanStep) -> Unit,
    onOpenMyPlan: () -> Unit,
    onOpenUnwind: () -> Unit,
    onOpenSleep: () -> Unit,
    onOpenSettings: () -> Unit,
    goodThingsDone: Boolean?,
    onWriteGoodThings: () -> Unit,
    onOpenHardShift: (() -> Unit)?,
    showHardShiftCard: Boolean,
    onHardShiftOk: () -> Unit,
    newMilestone: com.burnoutguard.core.Milestone?,
    onOpenMilestone: () -> Unit,
    onMilestoneShown: () -> Unit,
    progress: com.burnoutguard.core.CareProgress?,
    onOpenProgress: () -> Unit,
    shieldUsedOn: DayKey?,
    onShieldRowShown: () -> Unit,
    offerReminder: Boolean,
    onAnswerReminder: (Boolean, Int, Int) -> Boolean,
    breakIntoShift: Boolean,
    shiftInProgress: Boolean,
    onOpenOneMinuteBreathing: () -> Unit,
    simpleMode: Boolean,
    timeOff: TimeOffRange?,
) {
    NurseTabScreen(
        NurseSection.TODAY,
        title = stringResource(greeting(hour)),
        subtitle = today.longHeading(),
        onOpenSettings = onOpenSettings,
        illustration = Illustration.WELCOME,
    ) {
        UpdateBannerCard(updateBanner, onUpdate, onRestartForUpdate)
        timeOff?.let { TimeOffTodayLine(it, today) }
        // Under the header, above the check-in card. Simple mode (SB-10) hides both.
        if (!simpleMode) {
            progress?.let { ProgressStrip(it, onOpenProgress) }
            shieldUsedOn?.let { ShieldUsedRow(it, onShieldRowShown) }
        }
        if (checkIn != null) TodaySummary(checkIn, onEdit = onStartCheckIn) else CheckInPrompt(onStartCheckIn)
        // Directly under the check-in card, free for everyone.
        onOpenHardShift?.let { HardShiftTodayRow(it) }
        if (checkIn != null) ReminderOfferCard(offerReminder, onAnswerReminder)
        if (showHardShiftCard && onOpenHardShift != null) HardShiftNextDayCard(onHardShiftOk, onOpenHardShift)
        newMilestone?.let { NewMilestoneRow(it, onOpenMilestone, onMilestoneShown) }
        // One next step after the check-in: today's nudge, or Your next step when there is none.
        if (checkIn != null && nudge != null) {
            NudgeCard(nudge, onStartBreathing, onScheduleLunch, onScheduleBreak, breakIntoShift = breakIntoShift)
        } else {
            NextStepCard(burnoutMap, onOpenStep, onScheduleBreak, onOpenMyPlan, onOpenQuestions, onOpenOneMinuteBreathing)
        }
        QuickTiles(
            onUnwind = onOpenUnwind,
            onBreathe = onStartBreathing,
            onSleep = onOpenSleep,
            onMap = if (burnoutMap.latest == null) onOpenQuestions else onOpenBurnoutMap,
        )
        // After 18:00, until tonight's three good things are written (docs/NURSE-SHIFTS.md part 2),
        // and not while a roster shift is under way.
        if (goodThingsDone != null && !shiftInProgress && ThreeGoodThings.showsTodayRow(hour, goodThingsDone)) GoodThingsTodayRow(onWriteGoodThings)
        FindingOfTheDayCard(today, onOpenResearch)
        WellnessDisclaimer(Modifier.padding(top = 8.dp))
    }
}

/** "Your next step": the plan's first step, or the map questions before the first map. */
@Composable
private fun NextStepCard(
    record: NurseMapRecord,
    onOpenStep: (PlanStep) -> Unit,
    onScheduleBreak: () -> ZonedDateTime?,
    onOpenMyPlan: () -> Unit,
    onOpenQuestions: () -> Unit,
    onOpenOneMinuteBreathing: () -> Unit,
) {
    val context = LocalContext.current
    val step = record.latest?.let { NurseMap.plan(it.level).firstOrNull() }
    var breakStatus by rememberSaveable { mutableStateOfNullableString() }
    val requestBreak = rememberNotificationPermissionRequest { allowed ->
        val time = if (allowed) onScheduleBreak() else null
        breakStatus = time?.let { reminderTimeText(context, it) } ?: BREAK_FAILED
    }
    val ink = Burnout.section(NurseSection.PLAN).ink
    BgCard(spacing = 10) {
        Eyebrow(stringResource(R.string.next_step_eyebrow), NurseSection.PLAN)
        Text(
            step?.title ?: stringResource(R.string.next_step_none_title),
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
        )
        Text(step?.line ?: stringResource(R.string.next_step_none_line), style = MaterialTheme.typography.bodyLarge)
        breakStatus?.let { status ->
            Text(
                if (status == BREAK_FAILED) stringResource(R.string.nudge_break_failed) else stringResource(R.string.nudge_break_set, status),
                color = Burnout.colors.accent,
                style = MaterialTheme.typography.bodyMedium,
            )
        }
        PrimaryButton(stringResource(R.string.next_step_start), {
            when (step) {
                null -> onOpenQuestions()
                // As on the plan: a reminder 4 hours from now.
                PlanStep.PROTECT_BREAKS -> requestBreak()
                else -> onOpenStep(step)
            }
        })
        // Something short under Start (docs/SHIFTBLOOM-FIRST-WEEK.md D.13), unless the step is that already.
        if (step != null && step != PlanStep.BREATHING_1) {
            LinkButton(stringResource(R.string.next_step_one_minute), onOpenOneMinuteBreathing, Modifier.align(Alignment.CenterHorizontally), color = ink)
        }
        if (step != null) {
            LinkButton(stringResource(R.string.next_step_see_plan), onOpenMyPlan, Modifier.align(Alignment.CenterHorizontally), color = ink)
        }
    }
}

/**
 * "Same time tomorrow?" (docs/SHIFTBLOOM-FIRST-WEEK.md A.4): once, after the first check-in. The
 * time is now, rounded to 15 minutes; tapping it picks another. "Remind me" asks for notification
 * permission and turns the daily reminder on; "Not now" doesn't. Either answer hides it for good
 * (a reminder that couldn't be set says so until Today is left).
 */
@Composable
private fun ReminderOfferCard(offered: Boolean, onAnswer: (Boolean, Int, Int) -> Boolean) {
    val context = LocalContext.current
    val start = remember { LocalTime.now().let { FirstWeek.roundedReminderMinute(it.hour * 60 + it.minute) } }
    var minuteOfDay by rememberSaveable { androidx.compose.runtime.mutableIntStateOf(start) }
    var failed by rememberSaveable { androidx.compose.runtime.mutableStateOf(false) }
    val request = rememberNotificationPermissionRequest { allowed ->
        failed = !onAnswer(allowed, minuteOfDay / 60, minuteOfDay % 60) || !allowed
    }
    if (failed) {
        BgCard {
            Text(
                stringResource(R.string.reminder_card_failed),
                color = Burnout.colors.accent,
                style = MaterialTheme.typography.bodyMedium,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        }
        return
    }
    if (!offered) return
    val time = reminderTimeText(context, ZonedDateTime.now().with(LocalTime.of(minuteOfDay / 60, minuteOfDay % 60)))
    BgCard(spacing = 10) {
        Text(
            stringResource(R.string.reminder_card_title),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        Text(stringResource(R.string.reminder_card_line, time), style = MaterialTheme.typography.bodyLarge)
        val pickDescription = stringResource(R.string.reminder_card_pick_cd, time)
        LinkButton(
            time,
            {
                android.app.TimePickerDialog(
                    context, { _, h, m -> minuteOfDay = h * 60 + m }, minuteOfDay / 60, minuteOfDay % 60,
                    android.text.format.DateFormat.is24HourFormat(context),
                ).show()
            },
            Modifier.semantics { contentDescription = pickDescription },
        )
        PrimaryButton(stringResource(R.string.reminder_card_accept), request)
        LinkButton(stringResource(R.string.reminder_card_decline), { onAnswer(false, minuteOfDay / 60, minuteOfDay % 60) }, Modifier.align(Alignment.CenterHorizontally))
    }
}

/** Four tiles, two by two, each in its section's colour. */
@Composable
private fun QuickTiles(onUnwind: () -> Unit, onBreathe: () -> Unit, onSleep: () -> Unit, onMap: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionTile(stringResource(R.string.tile_unwind), R.drawable.ic_sparkle, NurseSection.TODAY, onUnwind, Modifier.weight(1f).fillMaxHeight())
            SectionTile(stringResource(R.string.tile_breathe), R.drawable.ic_leaf, NurseSection.INSIGHTS, onBreathe, Modifier.weight(1f).fillMaxHeight())
        }
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionTile(stringResource(R.string.tile_sleep), R.drawable.ic_moon, NurseSection.SLEEP, onSleep, Modifier.weight(1f).fillMaxHeight())
            SectionTile(stringResource(R.string.tile_map), R.drawable.ic_map, NurseSection.PLAN, onMap, Modifier.weight(1f).fillMaxHeight())
        }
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
            ScoreTile(stringResource(R.string.today_sleep), checkIn.sleep, Modifier.weight(1f), SLEEP_WORDS)
            ScoreTile(stringResource(R.string.today_energy), checkIn.energy, Modifier.weight(1f), ENERGY_WORDS)
            ScoreTile(stringResource(R.string.today_mood), checkIn.mood, Modifier.weight(1f), MOOD_WORDS)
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

private val SLEEP_WORDS = listOf(R.string.checkin_sleep_1, R.string.checkin_sleep_2, R.string.checkin_sleep_3, R.string.checkin_sleep_4, R.string.checkin_sleep_5)
private val ENERGY_WORDS = listOf(R.string.checkin_energy_1, R.string.checkin_energy_2, R.string.checkin_energy_3, R.string.checkin_energy_4, R.string.checkin_energy_5)
private val MOOD_WORDS = listOf(R.string.checkin_mood_1, R.string.checkin_mood_2, R.string.checkin_mood_3, R.string.checkin_mood_4, R.string.checkin_mood_5)

/**
 * One answer of today's check-in. Shiftbloom (docs/SHIFTBLOOM-TRUST.md SB-02b) shows "4 of 5"
 * with the answer's word under it, read as "Energy, 4 of 5, Good"; Burnout Guard keeps the bare number.
 */
@Composable
private fun ScoreTile(label: String, value: Int, modifier: Modifier = Modifier, words: List<Int> = emptyList()) {
    if (AppEdition.isNurse && value in 1..words.size) {
        NurseScoreTile(label, value, stringResource(words[value - 1]), modifier)
        return
    }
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

@Composable
private fun NurseScoreTile(label: String, value: Int, word: String, modifier: Modifier) {
    val description = stringResource(R.string.today_score_cd_nurse, label, value, word)
    Column(
        modifier
            .background(Burnout.colors.background, RoundedCornerShape(12.dp))
            .padding(vertical = 10.dp, horizontal = 4.dp)
            .clearAndSetSemantics { contentDescription = description },
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        SecondaryText(label, small = true)
        Text(stringResource(R.string.today_tile_value_nurse, value), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
        Text(word, style = MaterialTheme.typography.bodySmall, textAlign = TextAlign.Center)
    }
}

/** SB-10: "Time off from Dec 20 to Jan 10. Your streak is paused and reminders are quiet." */
@Composable
private fun TimeOffTodayLine(range: TimeOffRange, today: DayKey) {
    val (from, to) = timeOffDates(range, today)
    BgCard(spacing = 4) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_moon, Modifier.size(18.dp), tint = Burnout.colors.secondaryText)
            Text(stringResource(R.string.today_time_off_nurse, from, to), style = MaterialTheme.typography.bodyMedium, modifier = Modifier.padding(start = 8.dp))
        }
    }
}

/**
 * The two dates of a Time off line: medium dates without the year ("Dec 20" to "Jan 10", read
 * as the coming weeks). The year is added only when that would be ambiguous: a date more than
 * about six months from today.
 */
fun timeOffDates(range: TimeOffRange, today: DayKey, locale: java.util.Locale = java.util.Locale.getDefault()): Pair<String, String> {
    val far = kotlin.math.abs(range.start.daysSince(today)) > HALF_YEAR || kotlin.math.abs(range.end.daysSince(today)) > HALF_YEAR
    return if (far) range.start.mediumDate(locale) to range.end.mediumDate(locale) else range.start.shortDate(locale) to range.end.shortDate(locale)
}

private const val HALF_YEAR = 182

/** The day's single nudge. */
@Composable
fun NudgeCard(
    nudge: Nudge,
    onStartBreathing: () -> Unit,
    onScheduleLunch: () -> Boolean,
    onScheduleBreak: () -> ZonedDateTime? = { null },
    /** Shiftbloom (B.5): the break reminder goes 4 hours into the next shift in My shifts. */
    breakIntoShift: Boolean = false,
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
                        lunchText(context, if (status == LUNCH_SET) R.string.nudge_lunch_set else R.string.nudge_lunch_failed),
                        color = Burnout.colors.accent,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                } else {
                    PrimaryButton(lunchText(context, R.string.nudge_remind_lunch), requestPermission)
                }
            }
            NudgeAction.PLAN_TIME_OFF -> Text(
                stringResource(R.string.nudge_time_off),
                color = Burnout.colors.accent,
                style = MaterialTheme.typography.bodyMedium,
            )
            // Shiftbloom: shifts aren't 9 to 5, so the reminder is 4 hours from now.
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
                    PrimaryButton(
                        stringResource(if (breakIntoShift) R.string.nudge_remind_break_shift else R.string.nudge_remind_break),
                        requestBreakPermission,
                    )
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

/**
 * The lunch nudge's words. Shiftbloom (SB-06a) writes 12:30 in the phone's own clock format
 * ("12:30 PM" or "12:30"); Burnout Guard keeps its words.
 */
@Composable
private fun lunchText(context: Context, general: Int): String {
    if (!AppEdition.isNurse) return stringResource(general)
    val time = formatTime(context, 12, 30)
    return when (general) {
        R.string.nudge_lunch_set -> stringResource(R.string.nudge_lunch_set_nurse, time)
        R.string.nudge_lunch_failed -> stringResource(R.string.nudge_lunch_failed_nurse, time)
        else -> stringResource(R.string.nudge_remind_lunch_nurse, time)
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
