package com.burnoutguard.app.ui.screens

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.LifecycleResumeEffect
import com.burnoutguard.app.R
import com.burnoutguard.app.calendar.CalendarReader
import com.burnoutguard.app.calendar.ContentCalendarReader
import com.burnoutguard.app.calendar.PhoneCalendar
import com.burnoutguard.app.calendar.canReadCalendar
import com.burnoutguard.app.timeOfShiftMinute
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.CalendarEvent
import com.burnoutguard.core.CalendarImport
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ImportSkipReason
import com.burnoutguard.core.ImportedShift
import com.burnoutguard.core.Milestone
import com.burnoutguard.core.MilestoneResult
import com.burnoutguard.core.Milestones
import com.burnoutguard.core.NurseCalendar
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepKind
import java.time.ZonedDateTime
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/*
 * Nurse Burnout Guard's "Import from your calendar" (docs/NURSE-CALENDAR.md part 1), the
 * Milestones card on Insights and Today's one-time "New milestone" row (part 3). The engines
 * are in :core (NurseCalendar.kt).
 */

/** The preview card, for tests and the store picture. */
const val CALENDAR_PREVIEW_TAG = "calendarPreview"

/** The calendars ticked: the saved choice, or every calendar the first time (or when none of the saved ones is left). */
fun tickedCalendars(calendars: List<PhoneCalendar>, chosen: Set<Long>?): Set<Long> {
    val ids = calendars.map { it.id }.toSet()
    val kept = chosen?.intersect(ids)
    return if (kept.isNullOrEmpty() && (chosen == null || chosen.none { it in ids })) ids else kept.orEmpty()
}

/** The wording of a skip reason (outsideRange is never listed). */
private fun ImportSkipReason.text(): Int = when (this) {
    ImportSkipReason.ALL_DAY -> R.string.cal_skip_all_day
    ImportSkipReason.TOO_SHORT -> R.string.cal_skip_too_short
    ImportSkipReason.TOO_LONG -> R.string.cal_skip_too_long
    ImportSkipReason.SAME_DAY -> R.string.cal_skip_same_day
    ImportSkipReason.ALREADY_SCHEDULED, ImportSkipReason.OUTSIDE_RANGE -> R.string.cal_skip_already
}

/**
 * "Import from your calendar": asks for calendar access, reads the next 14 days from the
 * ticked calendars and previews the shifts it found. Nothing is saved until "Add {n} shifts",
 * which hands the chosen shifts to [onAdd]. Event titles stay in memory only.
 */
@Composable
fun CalendarImportScreen(
    roster: ShiftRoster,
    chosenCalendars: Set<Long>?,
    onChooseCalendars: (Set<Long>) -> Unit,
    onAdd: (List<RosterShift>) -> Unit,
    onBack: () -> Unit,
    now: ZonedDateTime = ZonedDateTime.now(),
    reader: CalendarReader? = null,
    io: CoroutineDispatcher = Dispatchers.IO,
) {
    val context = LocalContext.current
    val source = reader ?: remember(context) { ContentCalendarReader(context) }
    var granted by remember { mutableStateOf(canReadCalendar(context)) }
    var denied by rememberSaveable { mutableStateOf(false) }
    var asked by rememberSaveable { mutableStateOf(false) }
    var added by rememberSaveable { mutableStateOf<Int?>(null) }
    val request = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { ok ->
        granted = ok || canReadCalendar(context)
        denied = !granted
    }
    LaunchedEffect(Unit) {
        if (!granted && !asked) {
            asked = true
            request.launch(Manifest.permission.READ_CALENDAR)
        }
    }
    // Back from Settings with access turned on.
    LifecycleResumeEffect(Unit) {
        if (canReadCalendar(context)) {
            granted = true
            denied = false
        }
        onPauseOrDispose {}
    }

    AppScreen(title = stringResource(R.string.cal_import_title), onBack = onBack) {
        val done = added
        when {
            done != null -> AddedCard(done, onBack)
            granted -> ImportContent(roster, chosenCalendars, onChooseCalendars, now, source, io) { shifts ->
                onAdd(shifts)
                added = shifts.size
            }
            denied -> AccessOffCard {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                try {
                    context.startActivity(intent)
                } catch (_: android.content.ActivityNotFoundException) {
                    // No settings screen to open.
                }
            }
            else -> BgCard(spacing = 12) {
                Text(stringResource(R.string.cal_permission_reason), style = MaterialTheme.typography.bodyLarge)
                PrimaryButton(stringResource(R.string.cal_permission_allow), { request.launch(Manifest.permission.READ_CALENDAR) })
            }
        }
    }
}

/** "Calendar access is off. You can turn it on in Settings." with a button that opens the app's settings. */
@Composable
fun AccessOffCard(onOpenSettings: () -> Unit) {
    BgCard(spacing = 12) {
        Text(
            stringResource(R.string.cal_permission_off),
            style = MaterialTheme.typography.bodyLarge,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
        PrimaryButton(stringResource(R.string.cal_open_settings), onOpenSettings)
    }
}

@Composable
private fun AddedCard(count: Int, onDone: () -> Unit) {
    val colors = Burnout.section(NurseSection.SLEEP)
    Column(
        Modifier.fillMaxWidth().background(colors.tint, RoundedCornerShape(18.dp)).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_check_circle, Modifier.size(24.dp), tint = colors.ink)
            Spacer(Modifier.width(10.dp))
            Text(
                pluralStringResource(R.plurals.cal_added, count, count),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        }
        PrimaryButton(stringResource(R.string.done), onDone)
    }
}

@Composable
private fun ImportContent(
    roster: ShiftRoster,
    chosen: Set<Long>?,
    onChoose: (Set<Long>) -> Unit,
    now: ZonedDateTime,
    reader: CalendarReader,
    io: CoroutineDispatcher,
    onAdd: (List<RosterShift>) -> Unit,
) {
    val today = DayKey(now.toLocalDate())
    val calendars by produceState<List<PhoneCalendar>?>(null, reader) { value = withContext(io) { reader.calendars() } }
    val list = calendars
    if (list == null) {
        Reading()
        return
    }
    val ticked = remember(list, chosen) { tickedCalendars(list, chosen) }
    val events by produceState<List<CalendarEvent>?>(null, reader, ticked, today) {
        value = null
        value = withContext(io) { reader.events(ticked, today.date, NurseCalendar.DAYS, now.zone) }
    }
    val found = events
    if (found == null) {
        Reading()
    } else {
        val result = remember(found, roster, today) { NurseCalendar.importEvents(found, roster.shifts.map { it.date }.toSet(), today) }
        ImportPreview(result, now, onAdd)
    }
    CalendarsCard(list, ticked) { id, on -> onChoose(if (on) ticked + id else ticked - id) }
}

@Composable
private fun Reading() {
    val label = stringResource(R.string.cal_reading)
    Row(Modifier.fillMaxWidth().padding(vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        CircularProgressIndicator(Modifier.size(24.dp).semantics { contentDescription = label }, color = Burnout.section(NurseSection.SLEEP).ink)
        Spacer(Modifier.width(12.dp))
        SecondaryText(label)
    }
}

/**
 * The preview: "Found {n} shifts", a row for each (switch on by default, and a kind picker
 * to correct the guess), "Skipped {m}" that opens to the reasons, and "Add {n} shifts".
 */
@Composable
fun ImportPreview(result: CalendarImport, now: ZonedDateTime, onAdd: (List<RosterShift>) -> Unit) {
    val included = remember(result) { mutableStateMapOf<String, Boolean>() }
    val kinds = remember(result) { mutableStateMapOf<String, ShiftSleepKind>() }
    val chosen = result.shifts.filter { included[it.date.toString()] != false }
    BgCard(Modifier.testTag(CALENDAR_PREVIEW_TAG), spacing = 12) {
        Text(
            pluralStringResource(R.plurals.cal_found, result.shifts.size, result.shifts.size),
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        result.shifts.forEach { shift ->
            val key = shift.date.toString()
            PreviewRow(
                shift = shift,
                kind = kinds[key] ?: shift.kind,
                on = included[key] != false,
                now = now,
                onToggle = { included[key] = it },
                onKind = { kinds[key] = it },
            )
        }
        val skipped = result.listedSkipped
        if (skipped.isNotEmpty()) SkippedList(skipped.map { it.title to it.reason })
        PrimaryButton(
            pluralStringResource(R.plurals.cal_add, chosen.size, chosen.size),
            { onAdd(chosen.map { it.rosterShift(kinds[it.date.toString()] ?: it.kind) }) },
            enabled = chosen.isNotEmpty(),
        )
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun PreviewRow(
    shift: ImportedShift,
    kind: ShiftSleepKind,
    on: Boolean,
    now: ZonedDateTime,
    onToggle: (Boolean) -> Unit,
    onKind: (ShiftSleepKind) -> Unit,
) {
    val context = LocalContext.current
    fun time(minute: Int) = reminderTimeText(context, timeOfShiftMinute(shift.date, 0, minute, now))
    val line = stringResource(R.string.cal_shift_row, shift.date.dayLabel(), stringResource(kind.label()), time(shift.start), time(shift.end))
    val title = shift.title.ifBlank { stringResource(R.string.cal_no_title) }
    val sleep = Burnout.section(NurseSection.SLEEP)
    Column(
        Modifier
            .fillMaxWidth()
            .background(if (on) sleep.tint else Burnout.colors.background, RoundedCornerShape(14.dp))
            .padding(horizontal = 12.dp, vertical = 6.dp),
    ) {
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp)
                .toggleable(value = on, role = Role.Switch, onValueChange = onToggle),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(line, Modifier.weight(1f).padding(vertical = 6.dp), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.width(12.dp))
            Switch(checked = on, onCheckedChange = null)
        }
        // The event's title (never stored) and, while it is on, the kind picker.
        FlowRow(
            Modifier.fillMaxWidth().padding(bottom = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp, Alignment.End),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            SecondaryText(title, Modifier.weight(1f).align(Alignment.CenterVertically))
            if (on) KindPicker(kind, onKind)
        }
    }
}

/** The shift's kind as a chip that opens Day, Evening and Night. */
@Composable
private fun KindPicker(kind: ShiftSleepKind, onKind: (ShiftSleepKind) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val label = stringResource(kind.label())
    val description = stringResource(R.string.cal_kind_cd, label)
    val sleep = Burnout.section(NurseSection.SLEEP)
    Box {
        Row(
            Modifier
                .heightIn(min = 48.dp)
                .clip(RoundedCornerShape(14.dp))
                .background(Burnout.colors.card)
                .clickable(role = Role.Button) { open = true }
                .clearAndSetSemantics {
                    contentDescription = description
                    role = Role.Button
                }
                .padding(horizontal = 14.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(label, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = sleep.ink)
            Spacer(Modifier.width(6.dp))
            DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(18.dp).rotate(90f), tint = sleep.ink)
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }, containerColor = Burnout.colors.card) {
            ShiftSleepKind.entries.forEach { k ->
                DropdownMenuItem(
                    text = { Text(stringResource(k.label()), style = MaterialTheme.typography.bodyLarge) },
                    onClick = {
                        onKind(k)
                        open = false
                    },
                    modifier = Modifier.heightIn(min = 48.dp),
                )
            }
        }
    }
}

/** "Skipped {m}", which opens to each event and why. */
@Composable
private fun SkippedList(items: List<Pair<String, ImportSkipReason>>) {
    var expanded by rememberSaveable { mutableStateOf(false) }
    val state = stringResource(if (expanded) R.string.cal_expanded else R.string.cal_collapsed)
    Column {
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp)
                .clickable(role = Role.Button) { expanded = !expanded }
                .semantics(mergeDescendants = true) { stateDescription = state },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(R.string.cal_skipped, items.size),
                Modifier.weight(1f),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
            )
            DecorativeIcon(
                R.drawable.ic_chevron_right,
                Modifier.size(20.dp).rotate(if (expanded) 270f else 90f),
                tint = Burnout.colors.secondaryText,
            )
        }
        if (expanded) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                items.forEach { (title, reason) ->
                    Column(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}) {
                        Text(title.ifBlank { stringResource(R.string.cal_no_title) }, style = MaterialTheme.typography.bodyLarge)
                        SecondaryText(stringResource(reason.text()))
                    }
                }
            }
        }
    }
}

/** "Calendars": a switch for each calendar on the phone, remembered by id. */
@Composable
private fun CalendarsCard(calendars: List<PhoneCalendar>, ticked: Set<Long>, onToggle: (Long, Boolean) -> Unit) {
    BgCard(spacing = 4) {
        Eyebrow(stringResource(R.string.cal_calendars), NurseSection.SLEEP, Modifier.padding(bottom = 4.dp))
        if (calendars.isEmpty()) SecondaryText(stringResource(R.string.cal_no_calendars))
        calendars.forEachIndexed { i, calendar ->
            if (i > 0) CardDivider()
            com.burnoutguard.app.ui.components.SwitchRow(calendar.name, calendar.id in ticked) { onToggle(calendar.id, it) }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Milestones
// ---------------------------------------------------------------------------------------------

/**
 * "Milestones" under Your month: the reached badges in the Insights tint, newest first (up to
 * 6, then "See all"), the newest one's line, and the next goal with a thin progress bar.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun MilestonesCard(result: MilestoneResult, seen: List<String>, modifier: Modifier = Modifier) {
    val colors = Burnout.section(NurseSection.INSIGHTS)
    val badges = remember(result, seen) { Milestones.newestFirst(result.reached, seen) }
    var all by rememberSaveable { mutableStateOf(false) }
    BgCard(modifier, spacing = 12) {
        Eyebrow(stringResource(R.string.milestones_title), NurseSection.INSIGHTS)
        if (badges.isNotEmpty()) {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                (if (all) badges else badges.take(Milestones.SHOWN_BADGES)).forEach { Badge(it) }
            }
            // The newest one's line, with "See all" beside it when there are more than 6.
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(badges.first().line, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.secondaryText)
                if (badges.size > Milestones.SHOWN_BADGES) {
                    Spacer(Modifier.width(8.dp))
                    LinkButton(
                        stringResource(if (all) R.string.milestones_see_fewer else R.string.milestones_see_all),
                        { all = !all },
                        color = colors.ink,
                    )
                }
            }
        }
        result.next?.let { next ->
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(Milestones.nextText(result).orEmpty(), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                LinearProgressIndicator(
                    progress = { result.progress(next) },
                    modifier = Modifier.fillMaxWidth().height(6.dp).clip(RoundedCornerShape(3.dp)),
                    color = colors.ink,
                    trackColor = colors.tint,
                    gapSize = 0.dp,
                    drawStopIndicator = {},
                )
            }
        }
    }
}

@Composable
private fun Badge(milestone: Milestone) {
    val colors = Burnout.section(NurseSection.INSIGHTS)
    val description = stringResource(R.string.milestones_badge_cd, milestone.badge, milestone.line)
    Row(
        Modifier
            .clip(RoundedCornerShape(50))
            .background(colors.tint)
            .clearAndSetSemantics { contentDescription = description }
            .padding(horizontal = 12.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(16.dp), tint = colors.ink)
        Spacer(Modifier.width(6.dp))
        Text(milestone.badge, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold, color = colors.ink)
    }
}

/** Today's one-time "New milestone: {Badge}" row in the Insights tint. Tapping it opens Insights; [onShown] marks it seen. */
@Composable
fun NewMilestoneRow(milestone: Milestone, onOpen: () -> Unit, onShown: () -> Unit) {
    val shown by rememberUpdatedState(onShown)
    LaunchedEffect(milestone) { shown() }
    val colors = Burnout.section(NurseSection.INSIGHTS)
    val text = Milestones.newMilestoneText(milestone)
    val description = stringResource(R.string.milestones_new_cd, text)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(colors.tint)
            .clickable(role = Role.Button, onClick = onOpen)
            .semantics(mergeDescendants = true) { contentDescription = description }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(20.dp), tint = colors.ink)
        Spacer(Modifier.width(10.dp))
        Text(text, Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = colors.ink)
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = colors.ink)
    }
}
