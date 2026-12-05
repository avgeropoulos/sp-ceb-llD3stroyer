package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.GuidedSessions
import com.burnoutguard.core.HelpEvidence
import com.burnoutguard.core.HelpId
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.WhatHelps
import com.burnoutguard.core.WhatHelpsItem
import java.time.ZonedDateTime

/*
 * "What helps" (docs/NURSE-MAP.md §10), Nurse Burnout Guard only: the ways to lower
 * burnout that the evidence backs, ranked for this nurse in points on the up axis of the
 * map, each with its evidence, a plain reason and something to do about it. Reached from
 * a card on Today, a button under the level card and the Library. The numbers are in
 * :core (WhatHelps.kt).
 */

@Composable
private fun helpName(item: WhatHelpsItem): String = when (item.id) {
    HelpId.PROGRAM -> stringResource(R.string.helps_name_program)
    HelpId.BREAKS -> stringResource(R.string.helps_name_breaks)
    HelpId.SHIFT -> stringResource(R.string.helps_name_shift)
    HelpId.HOURS -> stringResource(R.string.helps_name_hours)
    HelpId.STAFFING -> {
        val fewer = item.fewerPatients ?: WhatHelps.STAFFING_FEWER
        pluralStringResource(R.plurals.helps_name_staffing, fewer, fewer)
    }
}

private fun helpWhy(id: HelpId): Int = when (id) {
    HelpId.PROGRAM -> R.string.helps_why_program
    HelpId.BREAKS -> R.string.helps_why_breaks
    HelpId.SHIFT -> R.string.helps_why_shift
    HelpId.HOURS -> R.string.helps_why_hours
    HelpId.STAFFING -> R.string.helps_why_staffing
}

private fun evidenceLabel(evidence: HelpEvidence): Int = when (evidence) {
    HelpEvidence.POOLED_TRIALS -> R.string.helps_evidence_pooled_trials
    HelpEvidence.POOLED_SURVEYS -> R.string.helps_evidence_pooled_surveys
    HelpEvidence.SURVEYS -> R.string.helps_evidence_surveys
}

@Composable
private fun pointsText(item: WhatHelpsItem): String {
    val n = NurseMap.rounded(item.points)
    return pluralStringResource(R.plurals.helps_points, n, n)
}

/** The evidence chip: strongest (pooled trials) boldest. */
@Composable
private fun EvidenceChip(evidence: HelpEvidence) {
    val colors = Burnout.colors
    val (fill, text) = when (evidence) {
        HelpEvidence.POOLED_TRIALS -> colors.accent to colors.onAccent
        HelpEvidence.POOLED_SURVEYS -> colors.accent.copy(alpha = 0.22f) to colors.text
        HelpEvidence.SURVEYS -> colors.divider to colors.text
    }
    Box(
        Modifier
            .background(fill, RoundedCornerShape(50))
            .padding(horizontal = 10.dp, vertical = 3.dp),
    ) {
        Text(stringResource(evidenceLabel(evidence)), style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold, color = text)
    }
}

/** The saved plan, or the latest change while its save is on the way (as on the map). */
@Composable
private fun rememberPlan(record: NurseMapRecord, onPlanChange: (NurseMapPlan) -> Unit): Pair<NurseMapPlan, (NurseMapPlan) -> Unit> {
    var edited by remember { mutableStateOf<NurseMapPlan?>(null) }
    LaunchedEffect(record.plan) { if (record.plan == edited) edited = null }
    return (edited ?: record.planOrDefault) to { plan: NurseMapPlan -> edited = plan; onPlanChange(plan) }
}

/** The screen. Every action goes somewhere that already exists in the app. */
@Composable
fun WhatHelpsScreen(
    record: NurseMapRecord,
    onBack: () -> Unit,
    /** "Add to my plan": the saved projection plan with a work change added or taken away. */
    onPlanChange: (NurseMapPlan) -> Unit = {},
    onTakeMap: () -> Unit = {},
    /** Opens a guided session by its id. */
    onOpenSession: (String) -> Unit = {},
    /** The 4-hour break reminder: when it will fire, or null if it couldn't be set. */
    onScheduleBreak: () -> ZonedDateTime? = { null },
    onOpenRecovery: () -> Unit = {},
    onOpenTalk: () -> Unit = {},
    model: NurseMapModel = NurseMapModel.bundled,
) {
    val profile = record.profile.takeIf { record.latest != null }
    val items = remember(profile, model) { WhatHelps.rank(profile, model) }
    val (plan, changePlan) = rememberPlan(record, onPlanChange)
    AppScreen(title = stringResource(R.string.helps_title), onBack = onBack) {
        SecondaryText(stringResource(R.string.helps_intro))
        if (profile == null) NoMapCard(onTakeMap)
        RankedChart(items, if (profile == null) null else plan, onPlanChange = changePlan, onOpenSession, onScheduleBreak, onOpenRecovery, onOpenTalk)
        AlsoShowedPromise(model, onOpenSession, onOpenTalk, onOpenRecovery)
        SecondaryText(stringResource(R.string.helps_footer), small = true)
        WellnessDisclaimer()
    }
}

@Composable
private fun NoMapCard(onTakeMap: () -> Unit) {
    BgCard(spacing = 12) {
        NurseIllustration(Illustration.MAP, maxHeight = 110.dp)
        Text(stringResource(R.string.helps_no_map), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
        PrimaryButton(stringResource(R.string.helps_no_map_button), onTakeMap)
    }
}

/** The ranked bar chart: one row per item, longest bar at the top, all on one scale. */
@Composable
private fun RankedChart(
    items: List<WhatHelpsItem>,
    /** Null before the map: there is no plan to add to yet. */
    plan: NurseMapPlan?,
    onPlanChange: (NurseMapPlan) -> Unit,
    onOpenSession: (String) -> Unit,
    onScheduleBreak: () -> ZonedDateTime?,
    onOpenRecovery: () -> Unit,
    onOpenTalk: () -> Unit,
) {
    val scale = items.maxOf { it.high }.coerceAtLeast(1.0)
    val axis = stringResource(R.string.helps_axis)
    val names = items.map { helpName(it) }
    val points = items.map { pointsText(it) }
    val summary = stringResource(
        R.string.helps_chart_cd,
        axis,
        items.indices.joinToString("; ") { "${names[it]}, ${points[it]}" } + ".",
    )
    BgCard(spacing = 14) {
        ChartMeaning(stringResource(R.string.helps_meaning))
        Text(
            axis,
            style = MaterialTheme.typography.labelLarge,
            color = Burnout.colors.secondaryText,
            modifier = Modifier.semantics { contentDescription = summary },
        )
        items.forEachIndexed { index, item ->
            if (index > 0) CardDivider()
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                val range = if (item.id == HelpId.PROGRAM) stringResource(R.string.helps_range, NurseMap.rounded(item.low), NurseMap.rounded(item.high)) else null
                // Name, points, range and evidence are read as one.
                Column(
                    Modifier.fillMaxWidth().semantics(mergeDescendants = true) {},
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Text(names[index], style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                    HelpBar(item, scale, top = index == 0)
                    HelpPointsLine(points[index], range, item.evidence)
                }
                Text(stringResource(helpWhy(item.id)), style = MaterialTheme.typography.bodyMedium)
                if (item.id == HelpId.PROGRAM && plan != null) {
                    Text(
                        pluralStringResource(R.plurals.helps_in_plan_days, plan.daysPerWeek, plan.daysPerWeek),
                        style = MaterialTheme.typography.bodyMedium,
                        fontWeight = FontWeight.SemiBold,
                        color = Burnout.colors.accent,
                    )
                }
                HelpActions(item, plan, onPlanChange, onOpenSession, onScheduleBreak, onOpenRecovery, onOpenTalk)
            }
        }
    }
}

/** "about 16 points lower", the program's range, and the evidence chip; wraps at large text. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun HelpPointsLine(points: String, range: String?, evidence: HelpEvidence) {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(10.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
        itemVerticalAlignment = Alignment.CenterVertically,
    ) {
        Text(points, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Bold)
        range?.let { SecondaryText(it) }
        EvidenceChip(evidence)
    }
}

/** One big bar (and, for the program, its likely range as a whisker). Decorative: the words say the same. */
@Composable
private fun HelpBar(item: WhatHelpsItem, scale: Double, top: Boolean) {
    val colors = Burnout.colors
    val bar = if (top) colors.accent else colors.accent.copy(alpha = 0.7f)
    val track = colors.divider.copy(alpha = 0.5f)
    val whisker = colors.text.copy(alpha = 0.7f)
    Canvas(Modifier.fillMaxWidth().height(28.dp)) {
        val h = 20.dp.toPx()
        val y = (size.height - h) / 2
        fun x(v: Double) = (v.coerceIn(0.0, scale) / scale).toFloat() * size.width
        drawRoundRect(track, Offset(0f, y), Size(size.width, h), CornerRadius(6.dp.toPx()))
        drawRoundRect(bar, Offset(0f, y), Size(x(item.points).coerceAtLeast(h), h), CornerRadius(6.dp.toPx()))
        // The program's likely range (the only row whose range comes from trials).
        if (item.id == HelpId.PROGRAM && item.high - item.low > 0.01) {
            val cy = size.height / 2
            val stroke = 2.dp.toPx()
            val lo = x(item.low)
            val hi = x(item.high) - stroke / 2
            drawLine(whisker, Offset(lo, cy), Offset(hi, cy), stroke, StrokeCap.Round)
            drawLine(whisker, Offset(lo, cy - 7.dp.toPx()), Offset(lo, cy + 7.dp.toPx()), stroke, StrokeCap.Round)
            drawLine(whisker, Offset(hi, cy - 7.dp.toPx()), Offset(hi, cy + 7.dp.toPx()), stroke, StrokeCap.Round)
        }
    }
}

private const val BREAK_FAILED = "failed"

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun HelpActions(
    item: WhatHelpsItem,
    plan: NurseMapPlan?,
    onPlanChange: (NurseMapPlan) -> Unit,
    onOpenSession: (String) -> Unit,
    onScheduleBreak: () -> ZonedDateTime?,
    onOpenRecovery: () -> Unit,
    onOpenTalk: () -> Unit,
) {
    val context = LocalContext.current
    var sessionsOpen by rememberSaveable(item.id) { mutableStateOf(false) }
    var breakStatus by rememberSaveable(item.id) { mutableStateOf<String?>(null) }
    val requestBreak = rememberNotificationPermissionRequest { allowed ->
        val time = if (allowed) onScheduleBreak() else null
        breakStatus = time?.let { reminderTimeText(context, it) } ?: BREAK_FAILED
    }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        when (item.id) {
            HelpId.PROGRAM -> ActionButton(stringResource(R.string.helps_action_session)) { sessionsOpen = !sessionsOpen }
            HelpId.BREAKS -> ActionButton(stringResource(R.string.helps_action_break)) { requestBreak() }
            HelpId.SHIFT, HelpId.HOURS -> ActionButton(stringResource(R.string.helps_action_ask), onClick = onOpenRecovery)
            HelpId.STAFFING -> ActionButton(stringResource(R.string.helps_action_talk), onClick = onOpenTalk)
        }
        val change = item.workChange
        if (change != null && plan != null) {
            PlanToggle(change in plan.workChanges) { onPlanChange(plan.toggling(change)) }
        }
    }
    if (item.id == HelpId.PROGRAM && sessionsOpen) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            GuidedSessions.all.forEach { session -> ActionButton(session.title, Modifier.fillMaxWidth()) { onOpenSession(session.id) } }
        }
    }
    breakStatus?.let { status ->
        Text(
            if (status == BREAK_FAILED) stringResource(R.string.nudge_break_failed) else stringResource(R.string.nudge_break_set, status),
            color = Burnout.colors.accent,
            style = MaterialTheme.typography.bodyMedium,
        )
    }
}

/** A soft, rounded button with a 48dp touch target. */
@Composable
private fun ActionButton(text: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Box(
        modifier
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(Burnout.colors.accent.copy(alpha = 0.14f))
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 12.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = Burnout.colors.accent, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
    }
}

/** "Add to my plan", or "In your plan" with a tick once it is on. */
@Composable
private fun PlanToggle(on: Boolean, onToggle: () -> Unit) {
    val colors = Burnout.colors
    Row(
        Modifier
            .heightIn(min = 48.dp)
            .clip(RoundedCornerShape(14.dp))
            .then(if (on) Modifier.background(colors.accent) else Modifier.border(2.dp, colors.accent, RoundedCornerShape(14.dp)))
            .toggleable(value = on, role = Role.Checkbox, onValueChange = { onToggle() })
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(
            if (on) R.drawable.ic_check_circle else R.drawable.ic_add,
            Modifier.size(20.dp),
            tint = if (on) colors.onAccent else colors.accent,
        )
        Spacer(Modifier.width(8.dp))
        Text(
            stringResource(if (on) R.string.helps_in_plan else R.string.helps_add),
            color = if (on) colors.onAccent else colors.accent,
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.Bold,
        )
    }
}

/** Results on other scales: no bars, just what was found, where, and a way to try it. */
@Composable
private fun AlsoShowedPromise(model: NurseMapModel, onOpenSession: (String) -> Unit, onOpenTalk: () -> Unit, onOpenRecovery: () -> Unit) {
    val groups = listOf(
        Triple(R.string.helps_also_pmr, listOf("pmr-covid-nurses", "pmr-icu-nurses"), R.string.helps_try_pmr to { onOpenSession(GuidedSessions.muscleRelaxation.id) }),
        Triple(R.string.helps_also_support, listOf("interventions-nurses-2024"), R.string.helps_talk to onOpenTalk),
        Triple(R.string.helps_also_schedule, listOf("schedule-choice"), R.string.helps_action_ask to onOpenRecovery),
    )
    BgCard(spacing = 12) {
        SectionTitle(stringResource(R.string.helps_also_title))
        SecondaryText(stringResource(R.string.helps_also_intro), small = true)
        groups.forEach { (title, ids, action) ->
            val found = ids.mapNotNull { model.intervention(it) }
            if (found.isEmpty()) return@forEach
            CardDivider()
            Text(stringResource(title), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, modifier = Modifier.semantics { heading() })
            found.forEach { i ->
                Text(i.wording, style = MaterialTheme.typography.bodyMedium)
                SecondaryText(i.citation, small = true)
            }
            ActionButton(stringResource(action.first), onClick = action.second)
        }
    }
}

/**
 * The top [count] rows of "What helps" as on the Today card (name, bar, points and
 * evidence) with the plain reason under each. Used by the burnout snapshot.
 */
@Composable
internal fun WhatHelpsTopRows(record: NurseMapRecord, count: Int, model: NurseMapModel = NurseMapModel.bundled) {
    val profile = record.profile.takeIf { record.latest != null }
    val items = remember(profile, model) { WhatHelps.rank(profile, model).take(count) }
    if (items.isEmpty()) return
    val scale = items.maxOf { it.points }.coerceAtLeast(1.0)
    items.forEachIndexed { index, item ->
        if (index > 0) CardDivider()
        Column(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(helpName(item), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Bold)
            HelpBar(item.copy(low = item.points, high = item.points), scale, top = index == 0)
            HelpPointsLine(pointsText(item), null, item.evidence)
            Text(stringResource(helpWhy(item.id)), style = MaterialTheme.typography.bodyMedium)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The card on Today
// ---------------------------------------------------------------------------------------------

/** "What helps you most": below the burnout map card on Today, with the top two items. */
@Composable
fun WhatHelpsCard(record: NurseMapRecord, onOpen: () -> Unit, model: NurseMapModel = NurseMapModel.bundled) {
    val profile = record.profile.takeIf { record.latest != null }
    val items = remember(profile, model) { WhatHelps.rank(profile, model).take(2) }
    val scale = items.maxOf { it.points }.coerceAtLeast(1.0)
    BgCard(Modifier.clip(RoundedCornerShape(18.dp)).clickable(onClickLabel = stringResource(R.string.helps_see), onClick = onOpen), spacing = 12) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(22.dp))
            Spacer(Modifier.width(8.dp))
            Text(
                stringResource(R.string.helps_title),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.semantics { heading() },
            )
        }
        items.forEachIndexed { index, item ->
            val name = helpName(item)
            val points = pointsText(item)
            Column(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(name, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Bold)
                HelpBar(item.copy(low = item.points, high = item.points), scale, top = index == 0)
                HelpPointsLine(points, null, item.evidence)
            }
        }
        if (profile == null) SecondaryText(stringResource(R.string.helps_no_map), small = true)
        PrimaryButton(stringResource(R.string.helps_see), onOpen)
    }
}
