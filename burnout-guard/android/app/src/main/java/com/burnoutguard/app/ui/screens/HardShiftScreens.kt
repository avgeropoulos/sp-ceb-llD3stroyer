package com.burnoutguard.app.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.HardShiftEntry
import com.burnoutguard.core.HardShiftFeeling
import com.burnoutguard.core.NurseTools
import kotlinx.coroutines.delay

/*
 * Nurse Burnout Guard's "After a hard shift" (docs/NURSE-TOOLS.md part 3): a calm, five-step
 * screen for after a code, a patient's death, violence, or any shift that stays with you.
 * Free for everyone: it never checks for a subscription.
 */

/** The pause on step 1, in seconds. */
const val HARD_SHIFT_PAUSE_SECONDS = 45
const val HARD_SHIFT_STEPS = 5

/**
 * The five steps, one screen each with "Next": take a moment (a 45-second pause), notice how
 * you are, one small thing for you, you don't have to carry this alone, and an optional save.
 * The feelings and note are kept only if the nurse saves at the end.
 */
@Composable
fun HardShiftScreen(
    onClose: () -> Unit,
    onOpenBreathing: () -> Unit,
    onOpenSleep: () -> Unit,
    onSave: (feelings: List<String>, note: String) -> Unit,
    onOpenSource: (String) -> Unit,
    initialStep: Int = 0,
) {
    var step by rememberSaveable { mutableIntStateOf(initialStep.coerceIn(0, HARD_SHIFT_STEPS - 1)) }
    var feelings by rememberSaveable { mutableStateOf(listOf<String>()) }
    var note by rememberSaveable { mutableStateOf("") }
    var saved by rememberSaveable { mutableStateOf(false) }
    val colors = Burnout.section(NurseSection.TODAY)

    BackHandler { if (step > 0 && !saved) step -= 1 else onClose() }

    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(horizontal = 24.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            LinkButton(stringResource(if (step == 0 || saved) R.string.hard_close else R.string.back), { if (step == 0 || saved) onClose() else step -= 1 })
            Spacer(Modifier.weight(1f))
            Text(
                stringResource(R.string.hard_step, step + 1, HARD_SHIFT_STEPS),
                style = MaterialTheme.typography.labelLarge,
                color = Burnout.colors.secondaryText,
            )
        }
        val progress = stringResource(R.string.hard_step, step + 1, HARD_SHIFT_STEPS)
        LinearProgressIndicator(
            progress = { (step + 1).toFloat() / HARD_SHIFT_STEPS },
            modifier = Modifier.fillMaxWidth().semantics { contentDescription = progress },
            color = colors.ink,
            trackColor = colors.tint,
            drawStopIndicator = {},
        )
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            when (step) {
                0 -> PauseStep(onOpenSource)
                1 -> FeelingsStep(feelings) { id -> feelings = if (id in feelings) feelings - id else feelings + id }
                2 -> SmallThingStep(note, { note = it.take(HardShiftEntry.MAX_NOTE) }, onOpenBreathing, onOpenSleep)
                3 -> SupportStep()
                else -> SaveStep(feelings, note, saved)
            }
        }
        if (step < HARD_SHIFT_STEPS - 1) {
            PrimaryButton(stringResource(R.string.next), { step += 1 }, Modifier.padding(bottom = 8.dp))
        } else if (!saved) {
            PrimaryButton(stringResource(R.string.hard_5_save), {
                onSave(HardShiftFeeling.entries.map { it.id }.filter { it in feelings }, note.trim())
                saved = true
            })
            LinkButton(stringResource(R.string.hard_5_skip), onClose, Modifier.align(Alignment.CenterHorizontally).padding(bottom = 8.dp))
        } else {
            PrimaryButton(stringResource(R.string.done), onClose, Modifier.padding(bottom = 8.dp))
        }
    }
}

@Composable
private fun StepTitle(text: String) {
    Text(text, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
}

/** Step 1: the pause, a gentle 45-second timer with the screen kept on and a soft haptic at the end. */
@Composable
private fun PauseStep(onOpenSource: (String) -> Unit) {
    StepTitle(stringResource(R.string.hard_1_title))
    Text(stringResource(R.string.hard_1_body), style = MaterialTheme.typography.bodyLarge)
    var left by rememberSaveable { mutableIntStateOf(-1) }
    val haptics = LocalHapticFeedback.current
    val view = LocalView.current
    if (left > 0) {
        DisposableEffect(Unit) {
            view.keepScreenOn = true
            onDispose { view.keepScreenOn = false }
        }
        LaunchedEffect(left) {
            delay(1000)
            left -= 1
            if (left == 0) haptics.performHapticFeedback(HapticFeedbackType.Confirm)
        }
    }
    val colors = Burnout.section(NurseSection.TODAY)
    Box(
        Modifier.fillMaxWidth().padding(vertical = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Box(
            Modifier.size(160.dp).background(colors.tint, CircleShape).border(3.dp, colors.ink.copy(alpha = if (left > 0) 1f else 0.35f), CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                if (left > 0) "$left" else "$HARD_SHIFT_PAUSE_SECONDS",
                style = MaterialTheme.typography.displaySmall,
                fontWeight = FontWeight.Bold,
                color = colors.ink,
            )
        }
    }
    when {
        left > 0 -> Text(
            stringResource(R.string.hard_1_running, left),
            style = MaterialTheme.typography.bodyLarge,
            color = Burnout.colors.secondaryText,
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
        )
        left == 0 -> Text(
            stringResource(R.string.hard_1_done),
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
        else -> PrimaryButton(stringResource(R.string.hard_1_begin), { left = HARD_SHIFT_PAUSE_SECONDS })
    }
    SourceLine(onOpenSource)
}

/** The honest line and the-pause-code-blue. */
@Composable
private fun SourceLine(onOpenSource: (String) -> Unit) {
    val entry = EvidenceLibrary.entry(NurseTools.HARD_SHIFT_EVIDENCE)
    Column {
        SecondaryText(stringResource(R.string.hard_1_honest), small = true)
        entry?.let { e ->
            Box(Modifier.heightIn(min = 48.dp).clickable(role = Role.Button) { onOpenSource(e.id) }, contentAlignment = Alignment.CenterStart) {
                Text(stringResource(R.string.chart_source, e.shortSource), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.accent)
            }
        }
    }
}

/** Step 2: any number of feelings. */
@Composable
private fun FeelingsStep(selected: List<String>, onToggle: (String) -> Unit) {
    StepTitle(stringResource(R.string.hard_2_title))
    SecondaryText(stringResource(R.string.hard_2_line))
    FlowRow2 {
        HardShiftFeeling.entries.forEach { feeling ->
            val on = feeling.id in selected
            val colors = Burnout.section(NurseSection.TODAY)
            Box(
                Modifier
                    .heightIn(min = 48.dp)
                    .clip(RoundedCornerShape(50))
                    .background(if (on) colors.tint else Burnout.colors.card)
                    .border(1.5.dp, if (on) colors.ink else Burnout.colors.divider, RoundedCornerShape(50))
                    .clickable(role = Role.Checkbox) { onToggle(feeling.id) }
                    .semantics { this.selected = on }
                    .padding(horizontal = 18.dp, vertical = 12.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(feeling.label, style = MaterialTheme.typography.bodyLarge, fontWeight = if (on) FontWeight.SemiBold else null, color = if (on) colors.ink else Burnout.colors.text)
            }
        }
    }
}

/** Step 3: slow breathing, a private note or tonight's sleep. */
@Composable
private fun SmallThingStep(note: String, onNote: (String) -> Unit, onOpenBreathing: () -> Unit, onOpenSleep: () -> Unit) {
    StepTitle(stringResource(R.string.hard_3_title))
    var writing by rememberSaveable { mutableStateOf(note.isNotEmpty()) }
    ChoiceRow(stringResource(R.string.hard_3_breathe), R.drawable.ic_leaf, NurseSection.INSIGHTS, onOpenBreathing)
    ChoiceRow(stringResource(R.string.hard_3_write), R.drawable.ic_library, NurseSection.PLAN) { writing = true }
    if (writing) {
        OutlinedTextField(
            value = note,
            onValueChange = onNote,
            label = { Text(stringResource(R.string.hard_3_write)) },
            placeholder = { Text(stringResource(R.string.hard_3_note_hint)) },
            supportingText = { Text(stringResource(R.string.hard_3_note_count, note.length, HardShiftEntry.MAX_NOTE)) },
            minLines = 4,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
            modifier = Modifier.fillMaxWidth(),
        )
    }
    ChoiceRow(stringResource(R.string.hard_3_sleep), R.drawable.ic_moon, NurseSection.SLEEP, onOpenSleep)
}

@Composable
private fun ChoiceRow(text: String, icon: Int, section: NurseSection, onClick: () -> Unit) {
    val colors = Burnout.section(section)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 56.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(colors.tint)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(icon, Modifier.size(22.dp), tint = colors.ink)
        Spacer(Modifier.width(12.dp))
        Text(text, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, color = colors.ink)
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = colors.ink)
    }
}

/** Step 4: people who can help, 988 with a call button, and the employee assistance program. */
@Composable
private fun SupportStep() {
    val context = LocalContext.current
    StepTitle(stringResource(R.string.hard_4_title))
    Text(stringResource(R.string.hard_4_body), style = MaterialTheme.typography.bodyLarge)
    BgCard(spacing = 10) {
        Text(stringResource(R.string.hard_4_988), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
        PrimaryButton(stringResource(R.string.map_call_988), { dial988(context) })
    }
    BgCard(spacing = 6) {
        Text(stringResource(R.string.hard_4_eap), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
        SecondaryText(stringResource(R.string.hard_4_eap_line))
    }
}

/** Step 5: save the feelings and note as a private entry, or finish without saving. */
@Composable
private fun SaveStep(feelings: List<String>, note: String, saved: Boolean) {
    StepTitle(stringResource(R.string.hard_5_title))
    Text(stringResource(R.string.hard_5_line), style = MaterialTheme.typography.bodyLarge)
    if (feelings.isNotEmpty()) {
        val labels = HardShiftFeeling.entries.filter { it.id in feelings }.joinToString(", ") { it.label }
        SecondaryText(stringResource(R.string.hard_5_feelings, labels))
    }
    if (note.isNotBlank()) SecondaryText(note.trim())
    if (saved) {
        Text(
            stringResource(R.string.hard_5_saved),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            color = Burnout.section(NurseSection.TODAY).ink,
            modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
    }
}

// ---------------------------------------------------------------------------------------------
// The entry points on Today
// ---------------------------------------------------------------------------------------------

/** Today's "Hard shift?" row, always at the bottom. */
@Composable
fun HardShiftTodayRow(onOpen: () -> Unit) {
    val colors = Burnout.section(NurseSection.TODAY)
    val description = stringResource(R.string.hard_row_cd)
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(Burnout.colors.card)
            .clickable(role = Role.Button, onClick = onOpen)
            .semantics(mergeDescendants = true) { contentDescription = description }
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(32.dp).background(colors.tint, CircleShape), contentAlignment = Alignment.Center) {
            DecorativeIcon(R.drawable.ic_heart, Modifier.size(18.dp), tint = colors.ink)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Text(stringResource(R.string.hard_row), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            Text(stringResource(R.string.hard_card_moment), style = MaterialTheme.typography.bodyMedium, color = colors.ink)
        }
        Spacer(Modifier.width(4.dp))
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = colors.ink)
    }
}

/** The quiet card the day after a saved entry. */
@Composable
fun HardShiftNextDayCard(onOk: () -> Unit, onTakeMoment: () -> Unit) {
    BgCard(spacing = 10) {
        Text(stringResource(R.string.hard_card), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
        FlowRow2 {
            LinkButton(stringResource(R.string.hard_card_ok), onOk, color = Burnout.section(NurseSection.TODAY).ink)
            LinkButton(stringResource(R.string.hard_card_moment), onTakeMoment, color = Burnout.section(NurseSection.TODAY).ink)
        }
    }
}
