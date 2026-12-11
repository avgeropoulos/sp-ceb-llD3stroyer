package com.burnoutguard.app.ui.screens

import android.app.TimePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.nextScheduledShift
import com.burnoutguard.app.rosterShift
import com.burnoutguard.app.timeOfShiftMinute
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NavRow
import com.burnoutguard.core.ShiftbloomTrust
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.longHeading
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.weekdayLong
import com.burnoutguard.app.ui.weekdayShort
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftAlert
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSchedule
import com.burnoutguard.core.ShiftSleepItemId
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepPlanner
import java.time.ZonedDateTime
import java.time.format.TextStyle
import java.util.Locale

/*
 * Shiftbloom's "My shifts" (docs/NURSE-SHIFTS.md part 1), at the top of the Sleep
 * tab: the next 14 days, the next shift's sleep plan in one line, heads-ups about long runs
 * of nights and short gaps, and reminders before every shift. The engine is in :core
 * (ShiftSchedule.kt).
 */

/** The day sheet's content, for tests. */
const val SHIFT_DAY_SHEET_TAG = "shiftDaySheet"

/** The strip tile's label: "Day", "Eve" or "Night". */
private val ShiftSleepKind.shortLabel: Int
    get() = when (this) {
        ShiftSleepKind.DAY -> R.string.shifts_label_day
        ShiftSleepKind.EVENING -> R.string.shifts_label_eve
        ShiftSleepKind.NIGHT -> R.string.shifts_label_night
    }

/** Sun, sunset or moon. */
private val ShiftSleepKind.icon: Int
    get() = when (this) {
        ShiftSleepKind.DAY -> R.drawable.ic_sun
        ShiftSleepKind.EVENING -> R.drawable.ic_sunset
        ShiftSleepKind.NIGHT -> R.drawable.ic_moon
    }

private val ShiftAlert.Kind.icon: Int
    get() = when (this) {
        ShiftAlert.Kind.NIGHT_RUN -> R.drawable.ic_moon
        ShiftAlert.Kind.QUICK_RETURN -> R.drawable.ic_clock
        ShiftAlert.Kind.OVERLAP -> R.drawable.ic_calendar
    }

/**
 * "My shifts": [roster] as saved (from yesterday on), [commute] the planner's. A day is
 * saved with [onSaveShift] (null for "Off"); [onSetReminders] turns "Remind me before each
 * shift" on or off and returns false when it couldn't be turned on; the next-shift line
 * hands its shift to [onLoadShift].
 */
@Composable
fun MyShiftsCard(
    roster: ShiftRoster,
    commute: Int,
    now: ZonedDateTime,
    onSaveShift: (DayKey, RosterShift?) -> Unit,
    onSetReminders: (Boolean) -> Boolean,
    onLoadShift: (RosterShift) -> Unit,
    onOpenSource: (String) -> Unit,
    /** "Thinking of picking it up?" on a day with no shift (docs/NURSE-TOOLS.md part 1); null hides the row. */
    onPickUp: ((DayKey) -> Unit)? = null,
    /** "Import from your calendar" (docs/NURSE-CALENDAR.md part 1); null hides the row. */
    onImport: (() -> Unit)? = null,
    /** "Add to your calendar" (docs/NURSE-CALENDAR.md part 2), shown while the strip has a shift; null hides the row. */
    onExport: (() -> Unit)? = null,
    /** "Thinking of picking up a shift?" (docs/SHIFTBLOOM-FIRST-WEEK.md E.19): Should I pick up this shift? for any day; null hides it. */
    onPickUpAny: (() -> Unit)? = null,
    /** E.19: the one-time Next shift widget tip, shown after the first shift saved; null hides it. */
    onDismissWidgetTip: (() -> Unit)? = null,
    /** SB-01: an alert's "Sources: A and B" row opens the list of its sources. */
    onOpenSources: (List<String>) -> Unit = { ids -> ids.firstOrNull()?.let(onOpenSource) },
    /**
     * SB-04: read-only (Your Shiftbloom without a plan): the strip and alerts show, but no day
     * opens for editing, the reminder switch and the extra rows are hidden, and one line says
     * editing is part of a plan.
     */
    readOnly: Boolean = false,
    onSeePlans: () -> Unit = {},
) {
    val today = DayKey(now.toLocalDate())
    var editing by rememberSaveable { mutableStateOf<String?>(null) }
    val result = remember(roster, commute, today) { roster.schedule(today, commute) }
    val alerts = remember(result, today) { ShiftSchedule.alerts(result) { today.adding(it).weekdayLong() } }

    BgCard(spacing = 12) {
        Eyebrow(stringResource(R.string.shifts_title), NurseSection.SLEEP)
        ShiftStrip(roster, today, enabled = !readOnly) { editing = it.toString() }
        if (roster.upcoming(today).isEmpty()) {
            Text(stringResource(R.string.shifts_empty), style = MaterialTheme.typography.bodyLarge)
        }
        if (readOnly) {
            nextScheduledShift(roster, commute, now)?.let { next ->
                NextShiftLine(next.rosterShift(today), next.plan, now) { onSeePlans() }
            }
            alerts.forEach { AlertRow(it, onOpenSource, onOpenSources) }
            CardDivider()
            ReadOnlyRow(onSeePlans)
            return@BgCard
        }
        onImport?.let { CalendarRow(R.drawable.ic_calendar, stringResource(R.string.cal_import_row), stringResource(R.string.cal_import_line), it) }
        // Disabled while the strip has no shift (today or later) to add.
        onExport?.let {
            CalendarRow(R.drawable.ic_open_in_new, stringResource(R.string.cal_export_row), null, it, enabled = com.burnoutguard.core.ShiftCalendarFile.shifts(roster, today).isNotEmpty())
        }
        onDismissWidgetTip?.let { WidgetTip(it) }
        nextScheduledShift(roster, commute, now)?.let { next ->
            NextShiftLine(next.rosterShift(today), next.plan, now) { onLoadShift(next.rosterShift(today)) }
        }
        alerts.forEach { AlertRow(it, onOpenSource, onOpenSources) }
        onPickUpAny?.let { CalendarRow(R.drawable.ic_clock, stringResource(R.string.shifts_pick_up_row), null, it) }
        CardDivider()
        RemindersSwitch(roster.remindBeforeEachShift, onSetReminders)
    }

    editing?.let(DayKey::parse)?.let { date ->
        ShiftDaySheet(
            date = date,
            existing = roster.on(date),
            onDismiss = { editing = null },
            onSave = { shift ->
                onSaveShift(date, shift)
                editing = null
            },
            onPickUp = onPickUp?.let { pick ->
                {
                    editing = null
                    pick(date)
                }
            },
        )
    }
}

// ---------------------------------------------------------------------------------------------
// The strip
// ---------------------------------------------------------------------------------------------

/** Days shown at a time: 7, fewer when text is large so the labels still fit. */
@Composable
private fun visibleDays(): Int {
    val scale = LocalDensity.current.fontScale
    return when {
        scale >= 1.8f -> 3
        scale >= 1.3f -> 4
        scale >= 1.15f -> 5
        else -> 7
    }
}

/** The next 14 days, today first, scrolling sideways. */
@Composable
private fun ShiftStrip(roster: ShiftRoster, today: DayKey, enabled: Boolean = true, onOpenDay: (DayKey) -> Unit) {
    val gap = 6.dp
    val count = visibleDays()
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        val width: Dp = (maxWidth - gap * (count - 1)) / count
        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(gap)) {
            ShiftRoster.stripDays(today).forEach { date ->
                DayTile(date, roster.on(date), isToday = date == today, width = width, enabled = enabled) { onOpenDay(date) }
            }
        }
    }
}

@Composable
private fun DayTile(date: DayKey, shift: RosterShift?, isToday: Boolean, width: Dp, enabled: Boolean = true, onClick: () -> Unit) {
    val context = LocalContext.current
    val sleep = Burnout.section(NurseSection.SLEEP)
    val colors = Burnout.colors
    val dateText = date.dayLabel()
    val described = if (shift == null) {
        stringResource(R.string.shifts_day_off_cd, dateText)
    } else {
        val start = reminderTimeText(context, timeOfShiftMinute(date, 0, shift.start, ZonedDateTime.now()))
        val end = reminderTimeText(context, timeOfShiftMinute(date, 0, shift.end, ZonedDateTime.now()))
        stringResource(R.string.shifts_day_cd, dateText, stringResource(shift.kind.label()), start, end)
    }
    val description = if (isToday) stringResource(R.string.shifts_today_cd, described) else described
    val editLabel = stringResource(R.string.shifts_edit_day)
    val shape = RoundedCornerShape(14.dp)
    Column(
        Modifier
            .width(width)
            .heightIn(min = 48.dp)
            .clip(shape)
            .background(if (shift != null) sleep.tint else colors.background)
            .then(if (isToday) Modifier.border(2.dp, sleep.ink, shape) else Modifier)
            .then(
                if (enabled) {
                    Modifier
                        .clickable(role = Role.Button, onClickLabel = editLabel, onClick = onClick)
                        .clearAndSetSemantics {
                            contentDescription = description
                            role = Role.Button
                            onClick(label = editLabel) { onClick(); true }
                        }
                } else {
                    Modifier.clearAndSetSemantics { contentDescription = description }
                },
            )
            .padding(horizontal = 2.dp, vertical = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        Text(
            date.narrowWeekday(),
            style = MaterialTheme.typography.labelMedium,
            color = colors.secondaryText,
            maxLines = 1,
        )
        Text("${date.day}", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, maxLines = 1)
        if (shift != null) {
            DecorativeIcon(shift.kind.icon, Modifier.size(18.dp), tint = sleep.ink)
            Text(
                stringResource(shift.kind.shortLabel),
                style = MaterialTheme.typography.labelSmall,
                fontWeight = FontWeight.Bold,
                color = sleep.ink,
                maxLines = 1,
                softWrap = false,
            )
        } else {
            Spacer(Modifier.size(18.dp))
            Text(stringResource(R.string.shifts_off), style = MaterialTheme.typography.labelSmall, color = colors.secondaryText, maxLines = 1, softWrap = false)
        }
    }
}

/** The one-time tip after the first shift is saved (E.19), with "OK" to put it away. */
@Composable
private fun WidgetTip(onDismiss: () -> Unit) {
    val sleep = Burnout.section(NurseSection.SLEEP)
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(14.dp))
            .background(sleep.tint)
            .padding(start = 12.dp, end = 4.dp, top = 10.dp),
    ) {
        Row(verticalAlignment = Alignment.Top, modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite }) {
            DecorativeIcon(R.drawable.ic_sparkle, Modifier.padding(top = 2.dp).size(20.dp), tint = sleep.ink)
            Spacer(Modifier.width(10.dp))
            Text(
                stringResource(R.string.shifts_widget_tip),
                Modifier.weight(1f).padding(end = 8.dp),
                style = MaterialTheme.typography.bodyMedium,
                color = Burnout.colors.text,
            )
        }
        com.burnoutguard.app.ui.components.LinkButton(stringResource(R.string.ok), onDismiss, Modifier.align(Alignment.End), color = sleep.ink)
    }
}

/** "Import from your calendar" or "Add to your calendar": a 48dp row in the Sleep tint. */
@Composable
private fun CalendarRow(icon: Int, title: String, line: String?, onClick: () -> Unit, enabled: Boolean = true) {
    val sleep = Burnout.section(NurseSection.SLEEP)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(14.dp))
            .border(1.dp, sleep.tint, RoundedCornerShape(14.dp))
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick)
            .alpha(if (enabled) 1f else 0.45f)
            .semantics(mergeDescendants = true) {}
            .padding(horizontal = 12.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(32.dp).background(sleep.tint, androidx.compose.foundation.shape.CircleShape), contentAlignment = Alignment.Center) {
            DecorativeIcon(icon, Modifier.size(18.dp), tint = sleep.ink)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            if (line != null) SecondaryText(line)
        }
        Spacer(Modifier.width(4.dp))
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = sleep.ink)
    }
}

// ---------------------------------------------------------------------------------------------
// The next shift and the alerts
// ---------------------------------------------------------------------------------------------

/** "Next: Night, Tue 7:00 PM. Sleep 8:00 AM to 3:00 PM, last caffeine 2:00 AM." Tapping it loads the shift into the planner. */
@Composable
private fun NextShiftLine(shift: RosterShift, plan: com.burnoutguard.core.ShiftSleepPlan, now: ZonedDateTime, onClick: () -> Unit) {
    val context = LocalContext.current
    val sleep = Burnout.section(NurseSection.SLEEP)
    fun time(minute: Int) = reminderTimeText(context, timeOfShiftMinute(shift.date, 0, minute, now))
    val text = stringResource(
        R.string.shifts_next,
        stringResource(shift.kind.label()),
        shift.date.weekdayShort(),
        time(shift.start),
        time(plan.sleepStart),
        time(plan.sleepEnd),
        time(plan.minute(ShiftSleepItemId.CAFFEINE_CUTOFF) ?: plan.sleepStart),
    )
    val description = stringResource(R.string.shifts_next_cd, text)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(sleep.tint)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics(mergeDescendants = true) { contentDescription = description }
            .padding(horizontal = 12.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(shift.kind.icon, Modifier.size(20.dp), tint = sleep.ink)
        Spacer(Modifier.width(10.dp))
        Text(text, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = sleep.ink)
    }
}

/**
 * One alert in the Today tint. One source keeps its "Source: ..." line; two or more share one
 * row, "Sources: A and B" (docs/SHIFTBLOOM-TRUST.md SB-01), that opens the list of them, so the
 * rows never stack with gaps between their touch targets.
 */
@Composable
internal fun AlertRow(alert: ShiftAlert, onOpenSource: (String) -> Unit, onOpenSources: (List<String>) -> Unit = { ids -> ids.firstOrNull()?.let(onOpenSource) }) {
    val todayColors = Burnout.section(NurseSection.TODAY)
    val entries = alert.evidenceIds.mapNotNull { EvidenceLibrary.entry(it) }
    Row(
        Modifier
            .fillMaxWidth()
            .background(todayColors.tint, RoundedCornerShape(14.dp))
            .padding(start = 12.dp, end = 12.dp, top = 12.dp, bottom = if (entries.isEmpty()) 12.dp else 0.dp),
    ) {
        DecorativeIcon(alert.kind.icon, Modifier.padding(top = 2.dp).size(20.dp), tint = todayColors.ink)
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            Text(alert.text, style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.text)
            if (entries.isNotEmpty()) {
                val text = if (entries.size == 1) {
                    stringResource(R.string.chart_source, entries[0].shortSource)
                } else {
                    stringResource(R.string.shifts_sources_row, ShiftbloomTrust.joinNames(entries.map { it.shortSource }))
                }
                Box(
                    Modifier
                        .heightIn(min = 48.dp)
                        .clickable(role = Role.Button) { if (entries.size == 1) onOpenSource(entries[0].id) else onOpenSources(entries.map { it.id }) },
                    contentAlignment = Alignment.CenterStart,
                ) {
                    Text(text, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold, color = todayColors.ink)
                }
            }
        }
    }
}

/** SB-01: the sources of one My shifts alert, each row opening its own source page. */
@Composable
fun AlertSourcesScreen(ids: List<String>, onOpenSource: (String) -> Unit, onBack: () -> Unit) {
    AppScreen(title = stringResource(R.string.shifts_sources_title_nurse), onBack = onBack) {
        BgCard(spacing = 0) {
            ids.mapNotNull { EvidenceLibrary.entry(it) }.forEachIndexed { i, entry ->
                if (i > 0) CardDivider()
                NavRow(entry.shortSource, { onOpenSource(entry.id) })
            }
        }
    }
}

/** SB-04: "Editing is part of a Shiftbloom plan." with "See plans", on a read-only screen. */
@Composable
fun ReadOnlyRow(onSeePlans: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        SecondaryText(stringResource(R.string.read_only_line_nurse))
        LinkButton(stringResource(R.string.see_plans_nurse), onSeePlans)
    }
}

/** "Remind me before each shift", with why it went back off. */
@Composable
private fun ColumnScope.RemindersSwitch(saved: Boolean, onSetReminders: (Boolean) -> Boolean) {
    var on by remember(saved) { mutableStateOf(saved) }
    var failed by remember { mutableStateOf(false) }
    val request = rememberNotificationPermissionRequest { allowed ->
        val set = allowed && onSetReminders(true)
        on = set
        failed = !set
    }
    SwitchRow(stringResource(R.string.shifts_remind), on) { checked ->
        if (checked) {
            request()
        } else {
            onSetReminders(false)
            on = false
            failed = false
        }
    }
    if (failed) {
        Text(
            stringResource(R.string.sleep_reminder_failed),
            style = MaterialTheme.typography.bodyMedium,
            color = Burnout.colors.accent,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
    }
}

// ---------------------------------------------------------------------------------------------
// The day sheet
// ---------------------------------------------------------------------------------------------

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ShiftDaySheet(date: DayKey, existing: RosterShift?, onDismiss: () -> Unit, onSave: (RosterShift?) -> Unit, onPickUp: (() -> Unit)?) {
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        containerColor = Burnout.colors.card,
    ) {
        Column(Modifier.verticalScroll(rememberScrollState()).navigationBarsPadding()) {
            ShiftDayContent(date, existing, onPickUp = onPickUp, onSave = onSave)
        }
    }
}

/**
 * The day sheet's content: Day, Evening, Night or Off, then the start and end (the
 * planner's default times for the kind, or the day's saved times), then Save.
 */
@Composable
fun ShiftDayContent(date: DayKey, existing: RosterShift?, onPickUp: (() -> Unit)? = null, onSave: (RosterShift?) -> Unit) {
    val context = LocalContext.current
    val is24 = android.text.format.DateFormat.is24HourFormat(context)
    // Null is "Off".
    var kind by rememberSaveable(date.toString()) { mutableStateOf(existing?.kind) }
    var times by rememberSaveable(date.toString()) {
        mutableStateOf(existing?.let { it.start to it.end } ?: ShiftSleepPlanner.defaultTimes(ShiftSleepKind.DAY))
    }
    fun timeText(minute: Int) = reminderTimeText(context, timeOfShiftMinute(date, 0, minute, ZonedDateTime.now()))
    Column(
        Modifier.fillMaxWidth().testTag(SHIFT_DAY_SHEET_TAG).padding(horizontal = 20.dp).padding(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Text(
            date.longHeading(),
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        val options = ShiftSleepKind.entries.map<ShiftSleepKind, Pair<ShiftSleepKind?, String>> { it to stringResource(it.label()) } +
            (null to stringResource(R.string.shifts_off))
        val select = { chosen: ShiftSleepKind? ->
            if (chosen != kind && chosen != null) {
                times = if (existing?.kind == chosen) existing.start to existing.end else ShiftSleepPlanner.defaultTimes(chosen)
            }
            kind = chosen
        }
        if (LocalDensity.current.fontScale >= 1.3f) {
            // Four segments don't fit large text: one choice per row.
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                options.forEach { (value, label) -> OptionRow(label, value == kind) { select(value) } }
            }
        } else {
            Segmented(options, kind, onSelect = select)
        }
        val chosen = kind
        if (chosen != null) {
            val (start, end) = times
            val startsLabel = stringResource(R.string.sleep_starts)
            val endsLabel = stringResource(R.string.sleep_ends)
            FieldLabel(startsLabel)
            ValueChip(timeText(start), stringResource(R.string.sleep_change_time, "$startsLabel, ${timeText(start)}")) {
                TimePickerDialog(context, { _, h, m -> times = h * 60 + m to times.second }, start / 60, start % 60, is24).show()
            }
            FieldLabel(endsLabel)
            FlowRow2 {
                ValueChip(timeText(end), stringResource(R.string.sleep_change_time, "$endsLabel, ${timeText(end)}")) {
                    TimePickerDialog(context, { _, h, m -> times = times.first to h * 60 + m }, end / 60, end % 60, is24).show()
                }
                if (start + ShiftSleepPlanner.shiftLength(start, end) >= ShiftSleepPlanner.DAY_MINUTES) {
                    SecondaryText(stringResource(R.string.sleep_next_day), Modifier.align(Alignment.CenterVertically))
                }
            }
        }
        val valid = chosen == null || ShiftSleepPlanner.isValidLength(times.first, times.second)
        if (!valid) {
            Text(
                stringResource(R.string.sleep_invalid),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
                color = Burnout.colors.warm,
                textAlign = TextAlign.Start,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        }
        PrimaryButton(stringResource(R.string.shifts_save), { onSave(chosen?.let { RosterShift(date, it, times.first, times.second) }) }, enabled = valid)
        // A day with no shift: "Should I pick up this shift?" for it.
        if (existing == null && onPickUp != null) {
            val ink = Burnout.section(NurseSection.INSIGHTS).ink
            Row(
                Modifier
                    .fillMaxWidth()
                    .heightIn(min = 48.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(Burnout.section(NurseSection.INSIGHTS).tint)
                    .clickable(role = Role.Button, onClick = onPickUp)
                    .padding(horizontal = 14.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                DecorativeIcon(R.drawable.ic_clock, Modifier.size(20.dp), tint = ink)
                Spacer(Modifier.width(10.dp))
                Text(stringResource(R.string.pickup_row), Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = ink)
                DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = ink)
            }
        }
    }
}

/** "T" for Tuesday. */
private fun DayKey.narrowWeekday(locale: Locale = Locale.getDefault()): String = date.dayOfWeek.getDisplayName(TextStyle.NARROW, locale)
