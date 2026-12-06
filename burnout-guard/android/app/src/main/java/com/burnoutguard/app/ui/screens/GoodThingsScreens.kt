package com.burnoutguard.app.ui.screens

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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.weekdayShort
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.GoodThing
import com.burnoutguard.core.GoodThingsEntry
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.ThreeGoodThings

/*
 * Nurse Burnout Guard's "Three good things" (docs/NURSE-SHIFTS.md part 2): a card on My plan,
 * the evening entry sheet and the row on Today. The rules are in :core (ThreeGoodThings.kt).
 */

/** The prompt chips, in the spec's order. */
private val PROMPTS = listOf(
    R.string.gt_prompt_thanked,
    R.string.gt_prompt_colleague,
    R.string.gt_prompt_break,
    R.string.gt_prompt_laugh,
    R.string.gt_prompt_well,
)

/** The research behind the card, as one value for the Sources route ("See the research"). */
val GOOD_THINGS_RESEARCH: String = ThreeGoodThings.RESEARCH_IDS.joinToString(",")

/**
 * The card on My plan, below "Your plan": the line, "Write tonight's three" (or "Done for
 * today" and "Edit"), the 30-day count, the source, the evening reminder and the past entries.
 */
@Composable
fun GoodThingsCard(
    record: GoodThingsRecord,
    today: DayKey,
    onWrite: () -> Unit,
    onOpenSource: (String) -> Unit,
    onSetReminder: (Boolean) -> Boolean,
    onSetReminderTime: (Int, Int) -> Unit,
) {
    val ink = Burnout.section(NurseSection.PLAN).ink
    val done = record.isDone(today)
    val count = record.count(today)
    BgCard(spacing = 10) {
        Eyebrow(stringResource(R.string.gt_title), NurseSection.PLAN)
        Text(stringResource(R.string.gt_line), style = MaterialTheme.typography.bodyLarge)
        if (done) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Row(Modifier.weight(1f).semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.CenterVertically) {
                    DecorativeIcon(R.drawable.ic_check_circle, Modifier.size(22.dp), tint = ink)
                    Spacer(Modifier.width(8.dp))
                    Text(stringResource(R.string.gt_done), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                }
                LinkButton(stringResource(R.string.gt_edit), onWrite, color = ink)
            }
        } else {
            PrimaryButton(stringResource(R.string.gt_write), onWrite)
        }
        if (count > 0) {
            SecondaryText(pluralStringResource(R.plurals.gt_count, count, count))
        }
        EvidenceLibrary.entry(ThreeGoodThings.SOURCE_ID)?.let { entry ->
            // Side by side, or one under the other when they don't fit.
            FlowRow2 {
                Box(
                    Modifier.heightIn(min = 48.dp).clickable(role = Role.Button) { onOpenSource(entry.id) },
                    contentAlignment = Alignment.CenterStart,
                ) {
                    Text(stringResource(R.string.chart_source, entry.shortSource), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.accent)
                }
                LinkButton(stringResource(R.string.gt_see_research), { onOpenSource(GOOD_THINGS_RESEARCH) }, color = ink)
            }
        }
        CardDivider()
        ReminderRows(record, onSetReminder, onSetReminderTime)
    }
    PastEntries(record.recent(today))
}

@Composable
private fun ReminderRows(record: GoodThingsRecord, onSetReminder: (Boolean) -> Boolean, onSetReminderTime: (Int, Int) -> Unit) {
    var on by remember(record.reminderEnabled) { mutableStateOf(record.reminderEnabled) }
    var failed by remember { mutableStateOf(false) }
    val request = rememberNotificationPermissionRequest { allowed ->
        val set = allowed && onSetReminder(true)
        on = set
        failed = !set
    }
    SwitchRow(stringResource(R.string.gt_remind), on) { checked ->
        if (checked) {
            request()
        } else {
            onSetReminder(false)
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
    TimeRow(record.reminderHour, record.reminderMinute, onSetReminderTime)
}

/** "See past entries", then the last 30 days' entries, newest first. */
@Composable
private fun PastEntries(entries: List<GoodThingsEntry>) {
    if (entries.isEmpty()) return
    var open by rememberSaveable { mutableStateOf(false) }
    BgCard(spacing = 0) {
        val ink = Burnout.section(NurseSection.PLAN).ink
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp)
                .clickable(role = Role.Button) { open = !open }
                .padding(vertical = 8.dp)
                .semantics(mergeDescendants = true) {},
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(if (open) R.string.gt_past else R.string.gt_see_past),
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = if (open) FontWeight.SemiBold else FontWeight.Normal,
            )
            DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = ink)
        }
        if (open) {
            entries.forEach { entry ->
                CardDivider()
                Column(Modifier.fillMaxWidth().padding(vertical = 10.dp).semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(
                        "${entry.date.weekdayShort()}, ${entry.date.shortDate()}",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                        color = ink,
                        modifier = Modifier.semantics { heading() },
                    )
                    entry.items.forEach { item ->
                        if (item.what.isNotEmpty()) Text(item.what, style = MaterialTheme.typography.bodyLarge)
                        if (item.why.isNotEmpty()) SecondaryText(item.why)
                    }
                }
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The entry sheet
// ---------------------------------------------------------------------------------------------

/** The evening entry as a sheet over My plan. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GoodThingsSheet(existing: GoodThingsEntry?, onDismiss: () -> Unit, onSave: (List<GoodThing>) -> Unit) {
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        containerColor = Burnout.colors.card,
    ) {
        Column(Modifier.verticalScroll(rememberScrollState()).navigationBarsPadding().imePadding()) {
            GoodThingsEntryContent(existing, onSave)
        }
    }
}

/**
 * The entry: three numbered "What went well?" fields, each with a smaller "Why did it
 * happen?" under it, prompt chips under the first empty one, Save and the privacy line.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun GoodThingsEntryContent(existing: GoodThingsEntry?, onSave: (List<GoodThing>) -> Unit) {
    val start = ThreeGoodThings.editableItems(existing)
    var whats by rememberSaveable { mutableStateOf(start.map { it.what }) }
    var whys by rememberSaveable { mutableStateOf(start.map { it.why }) }
    val items = whats.indices.map { GoodThing(whats[it], whys[it]) }
    val chipsAt = ThreeGoodThings.firstEmptyIndex(items)
    val largeText = androidx.compose.ui.platform.LocalDensity.current.fontScale >= 1.3f
    val plan = Burnout.section(NurseSection.PLAN)
    val fieldColors = OutlinedTextFieldDefaults.colors(
        focusedBorderColor = plan.ink,
        focusedLabelColor = plan.ink,
        cursorColor = plan.ink,
        unfocusedBorderColor = Burnout.colors.divider,
    )
    Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp).padding(bottom = 24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(
            stringResource(R.string.gt_title),
            style = MaterialTheme.typography.headlineSmall,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.semantics { heading() },
        )
        whats.indices.forEach { i ->
            val number = stringResource(R.string.gt_number_cd, i + 1)
            Row(verticalAlignment = Alignment.Top) {
                Box(
                    Modifier
                        .padding(top = 10.dp)
                        // Grows with large text.
                        .sizeIn(minWidth = 32.dp, minHeight = 32.dp)
                        .background(plan.tint, CircleShape)
                        .padding(horizontal = 6.dp)
                        .clearAndSetSemantics { contentDescription = number; heading() },
                    contentAlignment = Alignment.Center,
                ) {
                    Text("${i + 1}", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, color = plan.ink)
                }
                Spacer(Modifier.width(12.dp))
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    OutlinedTextField(
                        value = whats[i],
                        onValueChange = { v -> whats = whats.toMutableList().also { it[i] = ThreeGoodThings.limited(v.replace('\n', ' ')) } },
                        modifier = Modifier.fillMaxWidth(),
                        placeholder = { Text(stringResource(R.string.gt_what)) },
                        // One line; with large text it wraps so nothing is cut off (new lines are still not allowed).
                        singleLine = !largeText,
                        textStyle = MaterialTheme.typography.bodyLarge,
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                    )
                    OutlinedTextField(
                        value = whys[i],
                        onValueChange = { v -> whys = whys.toMutableList().also { it[i] = ThreeGoodThings.limited(v) } },
                        modifier = Modifier.fillMaxWidth(),
                        placeholder = { Text(stringResource(R.string.gt_why), style = MaterialTheme.typography.bodyMedium) },
                        textStyle = MaterialTheme.typography.bodyMedium,
                        shape = RoundedCornerShape(12.dp),
                        colors = fieldColors,
                        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                    )
                    if (chipsAt == i) {
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            // A prompt already written is not offered again.
                            PROMPTS.map { stringResource(it) }.filter { it !in whats }.forEach { text ->
                                PromptChip(text) { whats = whats.toMutableList().also { it[i] = text } }
                            }
                        }
                    }
                }
            }
        }
        PrimaryButton(stringResource(R.string.gt_save), { onSave(ThreeGoodThings.cleaned(items)) }, enabled = ThreeGoodThings.canSave(items))
        SecondaryText(stringResource(R.string.gt_private))
    }
}

@Composable
private fun PromptChip(text: String, onClick: () -> Unit) {
    val plan = Burnout.section(NurseSection.PLAN)
    Box(
        Modifier
            .heightIn(min = 48.dp)
            .widthIn(min = 48.dp)
            .clip(RoundedCornerShape(50))
            .background(plan.tint)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.SemiBold, color = plan.ink)
    }
}

/** Today's row after 18:00 when tonight's three good things are not done. */
@Composable
fun GoodThingsTodayRow(onWrite: () -> Unit) {
    val plan = Burnout.section(NurseSection.PLAN)
    Row(
        Modifier
            .fillMaxWidth()
            .background(plan.tint, RoundedCornerShape(18.dp))
            .padding(start = 14.dp, end = 6.dp, top = 6.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(20.dp), tint = plan.ink)
        Spacer(Modifier.width(10.dp))
        Text(
            stringResource(R.string.gt_today_row),
            modifier = Modifier.weight(1f).padding(vertical = 8.dp),
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
        )
        LinkButton(stringResource(R.string.gt_today_write), onWrite, color = plan.ink)
    }
}
