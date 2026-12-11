package com.burnoutguard.app.ui.screens

import android.app.DatePickerDialog
import android.app.TimePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.PlannerReminder
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.PlannerReminderResult
import com.burnoutguard.app.timeOf
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftSleepItem
import com.burnoutguard.core.ShiftSleepItemId
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepPlan
import com.burnoutguard.core.ShiftSleepPlanner
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftType
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale

/*
 * The shift sleep planner (docs/NURSE-HOOK.md, part 3), Shiftbloom only: one
 * shift in, the hours around it out, from published sleep research, with two optional
 * reminders. The engine is in :core (ShiftSleepPlanner.kt).
 */

// ---------------------------------------------------------------------------------------------
// Defaults
// ---------------------------------------------------------------------------------------------

/** The next time the clock shows [minute] (minutes of the day), as the day it falls on. */
internal fun nextDayAt(minute: Int, now: ZonedDateTime): DayKey {
    val today = DayKey(now.toLocalDate())
    val todayAt = now.toLocalDate().atStartOfDay().plusMinutes(minute.toLong()).atZone(now.zone)
    return if (todayAt.isAfter(now)) today else today.adding(1)
}

/** First visit: the last check-in's shift if it was a day, evening or night shift (else Day), at its default times, next time round. */
fun defaultShiftSleep(latestShift: ShiftType?, now: ZonedDateTime): ShiftSleepSettings =
    withKind(ShiftSleepKind.from(latestShift) ?: ShiftSleepKind.DAY, null, now)

/** [kind] at its default times, next time round, keeping the commute from [from]. */
private fun withKind(kind: ShiftSleepKind, from: ShiftSleepSettings?, now: ZonedDateTime): ShiftSleepSettings {
    val (start, end) = ShiftSleepPlanner.defaultTimes(kind)
    return ShiftSleepSettings(
        kind = kind,
        startDay = nextDayAt(start, now),
        start = start,
        end = end,
        commute = from?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE,
        caffeineReminder = from?.caffeineReminder ?: false,
        windDownReminder = from?.windDownReminder ?: false,
    )
}

/**
 * The remembered inputs, moved to the next time round once that shift has ended (its
 * reminders, which were for the old shift, are switched off).
 */
fun ShiftSleepSettings.rolledForward(now: ZonedDateTime): ShiftSleepSettings {
    val end = timeOf(start + ShiftSleepPlanner.shiftLength(start, this.end), now.zone)
    if (end.isAfter(now)) return this
    return copy(startDay = nextDayAt(start, now), caffeineReminder = false, windDownReminder = false)
}

// ---------------------------------------------------------------------------------------------
// The screen
// ---------------------------------------------------------------------------------------------

/**
 * "Plan sleep around a shift". [saved] is what was entered last time (null on the first
 * visit). Every change goes to [onChange], which saves it and (re)schedules the reminders
 * that are on, and says what happened to each.
 */
@Composable
fun ShiftSleepScreen(
    saved: ShiftSleepSettings?,
    latestShift: ShiftType?,
    onChange: (ShiftSleepSettings) -> Map<PlannerReminder, PlannerReminderResult>,
    onOpenSource: (String) -> Unit,
    onBack: () -> Unit,
    now: ZonedDateTime = ZonedDateTime.now(),
) {
    AppScreen(title = stringResource(R.string.sleep_title), onBack = onBack) {
        ShiftSleepContent(saved, latestShift, onChange, onOpenSource, now)
    }
}

/** The planner's inputs for a scheduled shift: its kind, day and times, keeping the commute and reminder switches. */
fun ShiftSleepSettings.loading(shift: RosterShift): ShiftSleepSettings =
    copy(kind = shift.kind, startDay = shift.date, start = shift.start, end = shift.end)

/**
 * What the planner opens on: the next scheduled shift (My shifts) when the planner has not
 * been used or its last shift has ended, else what was entered last time, else the defaults.
 */
fun initialShiftSleep(saved: ShiftSleepSettings?, latestShift: ShiftType?, nextScheduled: RosterShift?, now: ZonedDateTime): ShiftSleepSettings {
    val rolled = saved?.rolledForward(now)
    if (nextScheduled != null && (rolled == null || rolled != saved)) {
        return (rolled ?: defaultShiftSleep(latestShift, now)).loading(nextScheduled)
    }
    return rolled ?: defaultShiftSleep(latestShift, now)
}

/** A request to load a scheduled shift into the planner (from the "Next" line); [id] makes each tap a new request. */
data class PlannerLoad(val shift: RosterShift, val id: Int)

/** The planner without its title: inputs, summary, timeline, reminders and footer (also the Sleep tab's content). */
@Composable
fun ShiftSleepContent(
    saved: ShiftSleepSettings?,
    latestShift: ShiftType?,
    onChange: (ShiftSleepSettings) -> Map<PlannerReminder, PlannerReminderResult>,
    onOpenSource: (String) -> Unit,
    now: ZonedDateTime = ZonedDateTime.now(),
    /** My shifts' next scheduled shift, the planner's default. */
    nextScheduled: RosterShift? = null,
    load: PlannerLoad? = null,
) {
    var settings by remember { mutableStateOf(initialShiftSleep(saved, latestShift, nextScheduled, now)) }
    // Why a switch went back off: its time has passed, or notifications are off.
    var notes by remember { mutableStateOf<Map<PlannerReminder, PlannerReminderResult>>(emptyMap()) }
    fun update(next: ShiftSleepSettings) {
        val results = onChange(next)
        settings = PlannerReminder.entries.fold(next) { acc, r ->
            val result = results[r]
            if (result == null || result == PlannerReminderResult.SET) acc else r.turnedOff(acc)
        }
        notes = results.filterValues { it != PlannerReminderResult.SET }
    }
    var asking by remember { mutableStateOf<PlannerReminder?>(null) }
    val requestNotifications = rememberNotificationPermissionRequest { allowed ->
        val reminder = asking ?: return@rememberNotificationPermissionRequest
        asking = null
        if (allowed) {
            update(reminder.turnedOn(settings))
        } else {
            notes = notes + (reminder to PlannerReminderResult.NOTIFICATIONS_OFF)
        }
    }
    // Opened on a scheduled shift: save it, so the reminders that are on follow it.
    LaunchedEffect(Unit) {
        if (nextScheduled != null && saved != null && settings != saved) update(settings)
    }
    LaunchedEffect(load) {
        load?.let { update(settings.loading(it.shift)) }
    }
    val plan = settings.plan

    run {
        Inputs(settings, now) { update(it) }
        if (plan == null) {
            Text(
                stringResource(R.string.sleep_invalid),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
                color = Burnout.colors.warm,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        } else {
            val time = rememberPlannerTime(settings, now)
            Text(
                stringResource(
                    R.string.sleep_summary,
                    time(plan.sleepStart),
                    time(plan.sleepEnd),
                    time(plan.minute(ShiftSleepItemId.CAFFEINE_CUTOFF) ?: plan.sleepStart),
                ),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
            )
            Timeline(plan, settings.startDay, time, onOpenSource)
            BgCard(spacing = 4) {
                PlannerReminder.entries.forEach { reminder ->
                    if (reminder.ordinal > 0) CardDivider()
                    SwitchRow(stringResource(reminder.label), reminder.isOn(settings)) { on ->
                        if (on) {
                            asking = reminder
                            requestNotifications()
                        } else {
                            update(reminder.turnedOff(settings))
                        }
                    }
                    notes[reminder]?.let { result ->
                        Text(
                            stringResource(
                                if (result == PlannerReminderResult.PASSED) R.string.sleep_time_passed else R.string.sleep_reminder_failed,
                            ),
                            style = MaterialTheme.typography.bodyMedium,
                            color = Burnout.colors.accent,
                            modifier = Modifier.padding(bottom = 8.dp).semantics { liveRegion = LiveRegionMode.Polite },
                        )
                    }
                }
            }
        }
        SecondaryText(stringResource(R.string.sleep_footer), small = true)
    }
}

private val PlannerReminder.label: Int
    get() = when (this) {
        PlannerReminder.CAFFEINE -> R.string.sleep_remind_caffeine
        PlannerReminder.WIND_DOWN -> R.string.sleep_remind_wind_down
    }

private fun PlannerReminder.turnedOn(settings: ShiftSleepSettings): ShiftSleepSettings = when (this) {
    PlannerReminder.CAFFEINE -> settings.copy(caffeineReminder = true)
    PlannerReminder.WIND_DOWN -> settings.copy(windDownReminder = true)
}

internal fun ShiftSleepKind.label(): Int = when (this) {
    ShiftSleepKind.DAY -> R.string.sleep_kind_day
    ShiftSleepKind.EVENING -> R.string.sleep_kind_evening
    ShiftSleepKind.NIGHT -> R.string.sleep_kind_night
}

/** A planner minute as the phone shows times ("7:00 PM" or "19:00"). */
@Composable
private fun rememberPlannerTime(settings: ShiftSleepSettings, now: ZonedDateTime): (Int) -> String {
    val context = LocalContext.current
    return remember(settings, now.zone, context) { { minute: Int -> reminderTimeText(context, settings.timeOf(minute, now.zone)) } }
}

/** "Mon, Dec 7". */
internal fun DayKey.dayLabel(locale: Locale = Locale.getDefault()): String =
    DateTimeFormatter.ofPattern(android.text.format.DateFormat.getBestDateTimePattern(locale, "EEEMMMd"), locale).format(date)

/** Shift kind, start date and time, end time, commute. */
@Composable
private fun Inputs(settings: ShiftSleepSettings, now: ZonedDateTime, onChange: (ShiftSleepSettings) -> Unit) {
    val context = LocalContext.current
    val time = rememberPlannerTime(settings, now)
    val is24 = android.text.format.DateFormat.is24HourFormat(context)
    BgCard(spacing = 12) {
        FieldLabel(stringResource(R.string.sleep_shift))
        Segmented(
            ShiftSleepKind.entries.map { it to stringResource(it.label()) },
            settings.kind,
            onSelect = { kind -> if (kind != settings.kind) onChange(withKind(kind, settings, now)) },
        )
        CardDivider()
        val startsLabel = stringResource(R.string.sleep_starts)
        FieldLabel(startsLabel)
        val dateText = settings.startDay.dayLabel()
        val startText = time(settings.start)
        FlowRow2 {
            ValueChip(dateText, stringResource(R.string.sleep_change_date, dateText)) {
                DatePickerDialog(
                    context,
                    { _, y, m, d -> onChange(settings.copy(startDay = DayKey(y, m + 1, d))) },
                    settings.startDay.year, settings.startDay.month - 1, settings.startDay.day,
                ).show()
            }
            ValueChip(startText, stringResource(R.string.sleep_change_time, "$startsLabel, $startText")) {
                TimePickerDialog(context, { _, h, m -> onChange(settings.copy(start = h * 60 + m)) }, settings.start / 60, settings.start % 60, is24).show()
            }
        }
        val endsLabel = stringResource(R.string.sleep_ends)
        FieldLabel(endsLabel)
        val endText = time(settings.end)
        val nextDay = settings.start + ShiftSleepPlanner.shiftLength(settings.start, settings.end) >= ShiftSleepPlanner.DAY_MINUTES
        FlowRow2 {
            ValueChip(endText, stringResource(R.string.sleep_change_time, "$endsLabel, $endText")) {
                TimePickerDialog(context, { _, h, m -> onChange(settings.copy(end = h * 60 + m)) }, settings.end / 60, settings.end % 60, is24).show()
            }
            if (nextDay) {
                SecondaryText(stringResource(R.string.sleep_next_day), Modifier.align(Alignment.CenterVertically))
            }
        }
        CardDivider()
        CommuteStepper(settings.commute) { onChange(settings.copy(commute = it)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FlowRow2(content: @Composable androidx.compose.foundation.layout.FlowRowScope.() -> Unit) {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(10.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        content = content,
    )
}

@Composable
internal fun FieldLabel(text: String) {
    Text(text, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
}

/** A tappable value (a date or a time) with a 48dp touch target. */
@Composable
internal fun ValueChip(text: String, description: String, onClick: () -> Unit) {
    Box(
        Modifier
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(Burnout.currentSection?.tint ?: Burnout.colors.accent.copy(alpha = 0.14f))
            .clickable(role = Role.Button, onClickLabel = description, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 12.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = Burnout.colors.text, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
    }
}

/** Commute, 0 to 120 minutes in steps of 5, with 48dp buttons. */
@Composable
private fun CommuteStepper(minutes: Int, onChange: (Int) -> Unit) {
    val label = stringResource(R.string.sleep_commute)
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        FieldLabel(label)
        Row(verticalAlignment = Alignment.CenterVertically) {
            val colors = IconButtonDefaults.filledTonalIconButtonColors(
                containerColor = Burnout.currentSection?.tint ?: Burnout.colors.accent.copy(alpha = 0.18f),
                contentColor = Burnout.colors.text,
            )
            val step = ShiftSleepSettings.COMMUTE_STEP
            FilledTonalIconButton(onClick = { onChange((minutes - step).coerceAtLeast(0)) }, enabled = minutes > 0, colors = colors, modifier = Modifier.size(48.dp)) {
                Icon(painterResource(R.drawable.ic_remove), contentDescription = stringResource(R.string.whatif_decrease, label))
            }
            Text(
                stringResource(R.string.sleep_commute_value, minutes),
                // Takes only the room the two buttons leave, so at large text the value wraps and the plus button stays on screen.
                modifier = Modifier.weight(1f, fill = false).padding(horizontal = 8.dp).widthIn(min = 140.dp).semantics { liveRegion = LiveRegionMode.Polite },
                textAlign = TextAlign.Center,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
            )
            FilledTonalIconButton(
                onClick = { onChange((minutes + step).coerceAtMost(ShiftSleepSettings.COMMUTE_MAX)) },
                enabled = minutes < ShiftSleepSettings.COMMUTE_MAX,
                colors = colors,
                modifier = Modifier.size(48.dp),
            ) {
                Icon(painterResource(R.drawable.ic_add), contentDescription = stringResource(R.string.whatif_increase, label))
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The timeline
// ---------------------------------------------------------------------------------------------

private val ShiftSleepItemId.title: Int
    get() = when (this) {
        ShiftSleepItemId.SHIFT_START -> R.string.sleep_item_shift_start
        ShiftSleepItemId.NAP -> R.string.sleep_item_nap
        ShiftSleepItemId.SHIFT_END -> R.string.sleep_item_shift_end
        ShiftSleepItemId.SUNGLASSES -> R.string.sleep_item_sunglasses
        ShiftSleepItemId.DRIVE_CHECK -> R.string.sleep_item_drive
        ShiftSleepItemId.CAFFEINE_CUTOFF -> R.string.sleep_item_caffeine
        ShiftSleepItemId.WIND_DOWN -> R.string.sleep_item_wind_down
        ShiftSleepItemId.SLEEP -> R.string.sleep_item_sleep
        ShiftSleepItemId.WAKE -> R.string.sleep_item_wake
    }

private val ShiftSleepItemId.line: Int?
    get() = when (this) {
        ShiftSleepItemId.NAP -> R.string.sleep_item_nap_line
        ShiftSleepItemId.SUNGLASSES -> R.string.sleep_item_sunglasses_line
        ShiftSleepItemId.DRIVE_CHECK -> R.string.sleep_item_drive_line
        ShiftSleepItemId.CAFFEINE_CUTOFF -> R.string.sleep_item_caffeine_line
        ShiftSleepItemId.WIND_DOWN -> R.string.sleep_item_wind_down_line
        ShiftSleepItemId.SLEEP -> R.string.sleep_item_sleep_line
        ShiftSleepItemId.SHIFT_START, ShiftSleepItemId.SHIFT_END, ShiftSleepItemId.WAKE -> null
    }

private val ShiftSleepItemId.icon: Int
    get() = when (this) {
        ShiftSleepItemId.SHIFT_START, ShiftSleepItemId.SHIFT_END -> R.drawable.ic_clock
        ShiftSleepItemId.NAP, ShiftSleepItemId.SLEEP -> R.drawable.ic_moon
        ShiftSleepItemId.SUNGLASSES -> R.drawable.ic_sunglasses
        ShiftSleepItemId.DRIVE_CHECK -> R.drawable.ic_car
        ShiftSleepItemId.CAFFEINE_CUTOFF -> R.drawable.ic_coffee
        ShiftSleepItemId.WIND_DOWN -> R.drawable.ic_leaf
        ShiftSleepItemId.WAKE -> R.drawable.ic_sun
    }

/** The rows, top to bottom, joined by a thin line through their icons. */
@Composable
internal fun Timeline(plan: ShiftSleepPlan, startDay: DayKey, time: (Int) -> String, onOpenSource: (String) -> Unit) {
    BgCard(spacing = 0) {
        plan.items.forEachIndexed { index, item ->
            TimelineRow(item, startDay, time, first = index == 0, last = index == plan.items.lastIndex, onOpenSource)
        }
    }
}

@Composable
private fun TimelineRow(item: ShiftSleepItem, startDay: DayKey, time: (Int) -> String, first: Boolean, last: Boolean, onOpenSource: (String) -> Unit) {
    val colors = Burnout.colors
    val (whenText, dayText) = if (item.id == ShiftSleepItemId.NAP) {
        stringResource(R.string.sleep_on_break) to null
    } else {
        time(item.minute) to dayLabel(item.minute, startDay)
    }
    val entry = item.id.evidenceId?.let { EvidenceLibrary.entry(it) }
    Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min)) {
        // When.
        Column(
            Modifier.width(84.dp).padding(top = 12.dp, end = 8.dp),
            horizontalAlignment = Alignment.End,
        ) {
            Text(whenText, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.End)
            dayText?.let { SecondaryText(it, small = true) }
        }
        // The icon on the line.
        Box(Modifier.width(36.dp).fillMaxHeight().clearAndSetSemantics {}, contentAlignment = Alignment.TopCenter) {
            Column(Modifier.fillMaxHeight(), horizontalAlignment = Alignment.CenterHorizontally) {
                Box(Modifier.width(2.dp).height(10.dp).background(if (first) colors.card else colors.divider))
                Box(
                    Modifier.size(32.dp).background(Burnout.currentSection?.tint ?: colors.accent.copy(alpha = 0.14f), CircleShape),
                    contentAlignment = Alignment.Center,
                ) {
                    DecorativeIcon(item.id.icon, Modifier.size(18.dp), tint = Burnout.currentSection?.ink ?: colors.accent)
                }
                Box(Modifier.width(2.dp).weight(1f).background(if (last) colors.card else colors.divider))
            }
        }
        // What.
        Column(
            Modifier.weight(1f).padding(start = 10.dp, top = 12.dp, bottom = if (last) 4.dp else 14.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(stringResource(item.id.title), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            item.id.line?.let { Text(stringResource(it), style = MaterialTheme.typography.bodyMedium) }
            entry?.let { e ->
                Text(
                    stringResource(R.string.chart_source, e.shortSource),
                    style = MaterialTheme.typography.bodyMedium,
                    color = colors.accent,
                    modifier = Modifier
                        .clickable(role = Role.Button) { onOpenSource(e.id) }
                        .heightIn(min = 48.dp)
                        .wrapContentHeight(Alignment.CenterVertically),
                )
            }
        }
    }
}

/** "the day before", "next day", or the date when it is further away; null on the start day. */
@Composable
private fun dayLabel(minute: Int, startDay: DayKey): String? {
    val offset = Math.floorDiv(minute, ShiftSleepPlanner.DAY_MINUTES)
    return when (offset) {
        0 -> null
        -1 -> stringResource(R.string.sleep_day_before)
        1 -> stringResource(R.string.sleep_next_day)
        else -> startDay.adding(offset).shortDate()
    }
}
