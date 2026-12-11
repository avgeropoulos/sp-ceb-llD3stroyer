package com.burnoutguard.app.ui.screens

import androidx.annotation.StringRes
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.NurseTabScreen
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NursesLikeYou
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.ProjectionScenarioId
import java.time.ZonedDateTime
import kotlin.math.roundToInt

/*
 * Shiftbloom's "My plan" tab (docs/NURSE-NAV.md §3) and the "Where you are" card
 * (§6): the map read at a glance as two meters and one sentence, then the plan.
 */

// ---------------------------------------------------------------------------------------------
// Where you are
// ---------------------------------------------------------------------------------------------

/** The words of the "Where you are" card, worked out from a map result. */
object WhereYouAre {
    /** The work-load percentile as shown: 0 to 100, rounded half away from zero. */
    fun percent(result: NurseMapResult): Int = NurseMap.rounded(result.percentile).coerceIn(0, 100)

    /** Meter 1's segment: the level band the score falls in (before any work-load step up). */
    fun segment(score: Double): MapLevel {
        val index = NurseMap.LEVEL_BANDS.indexOfFirst { (_, hi) -> score < hi }
        return MapLevel.entries[if (index < 0) MapLevel.entries.lastIndex else index]
    }

    /** "Heavier than {pct} of 100 US nurses" at 50 and up, else "Lighter than {100 - pct} of 100 US nurses". */
    fun loadText(pct: Int): Pair<Int, Int> =
        if (pct >= 50) R.string.where_load_heavier to pct else R.string.where_load_lighter to 100 - pct

    /** The one-sentence takeaway, from the level and the work load. */
    @StringRes
    fun takeaway(level: MapLevel, pct: Int): Int {
        val coping = level == MapLevel.STEADY || level == MapLevel.WATCH
        val heavy = pct >= 50
        return when {
            coping && !heavy -> R.string.where_takeaway_light_coping
            coping -> R.string.where_takeaway_heavy_coping
            !heavy -> R.string.where_takeaway_light_feeling
            else -> R.string.where_takeaway_heavy_feeling
        }
    }
}

/** From this font scale up, meter 1 names only the user's own segment. */
private const val ALL_SEGMENT_NAMES_MAX_FONT_SCALE = 1.3f

/**
 * "Where you are": the level chip, "How you feel" (four level segments with a marker at
 * the score), "Your work load" (lighter to heavier, with a marker at the percentile) and a
 * one-sentence takeaway. Screen readers hear one summary. After a Quick check: "From a Quick
 * check" and a link to the Full check ([onTakeFullCheck]; docs/NURSE-MAP.md §12).
 */
@OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
@Composable
fun WhereYouAreCard(
    result: NurseMapResult,
    modifier: Modifier = Modifier,
    onTakeFullCheck: () -> Unit = {},
    profile: NurseProfile? = null,
    /** SB-02: the result before [result]; with [showScore], the score line and its history line show. */
    previous: NurseMapResult? = null,
    showScore: Boolean = false,
) {
    val score = NurseMap.rounded(result.cbiScore).coerceIn(0, 100)
    val pct = WhereYouAre.percent(result)
    val segment = WhereYouAre.segment(result.cbiScore)
    val (loadRes, loadValue) = WhereYouAre.loadText(pct)
    val loadText = stringResource(loadRes, loadValue)
    val takeaway = stringResource(WhereYouAre.takeaway(result.level, pct))
    val likeYou = remember(profile?.sex, profile?.age) { profile?.let { NursesLikeYou.of(it.sex, it.age) } }
    val likeYouNote = stringResource(R.string.like_you_note)
    val scoreStory = if (showScore) listOfNotNull(scoreLineText(result), scoreHistoryText(result, previous), levelNoteText(result)).joinToString(" ") + " " else ""
    val summary = scoreStory + stringResource(R.string.where_cd, score, segment.title, loadText, takeaway) +
        (likeYou?.let { " ${it.text} $likeYouNote" } ?: "")
    // One summary for screen readers: the whole card, or (after a Quick check, so the link
    // stays its own button) everything above the note.
    val quick = result.check == MapCheck.QUICK
    val readAsOne = Modifier.clearAndSetSemantics { contentDescription = summary }
    BgCard(if (quick) modifier else modifier.then(readAsOne), spacing = 12) {
        WhereYouAreSummary(result, score, pct, segment, loadText, takeaway, likeYou, if (quick) readAsOne else Modifier, if (showScore) previous else null, showScore)
        if (quick) {
            CardDivider()
            Column {
                SecondaryText(stringResource(R.string.where_from_quick))
                LinkButton(
                    stringResource(R.string.where_take_full),
                    onTakeFullCheck,
                    Modifier.offset(x = (-12).dp),
                    color = Burnout.section(NurseSection.PLAN).ink,
                )
            }
        }
    }
}

/** The card's meters and takeaway, read as one summary. */
@OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
@Composable
private fun WhereYouAreSummary(
    result: NurseMapResult,
    score: Int,
    pct: Int,
    segment: MapLevel,
    loadText: String,
    takeaway: String,
    likeYou: NursesLikeYou?,
    modifier: Modifier,
    previous: NurseMapResult? = null,
    showScore: Boolean = false,
) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        // The chip moves under the eyebrow when both don't fit (large text).
        androidx.compose.foundation.layout.FlowRow(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalArrangement = Arrangement.spacedBy(6.dp),
            itemVerticalAlignment = Alignment.CenterVertically,
        ) {
            Eyebrow(stringResource(R.string.where_title), NurseSection.PLAN, Modifier.padding(end = 8.dp))
            LevelChip(result.level)
        }
        // SB-02: the score with its check and date, the history line, and why the level was raised.
        if (showScore) {
            levelNoteText(result)?.let { Text(it, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold) }
            ScoreStoryLines(result, previous)
        }
        MeterTitle(stringResource(R.string.where_feel))
        FeelMeter(result.cbiScore, score, segment)
        CardDivider()
        MeterTitle(stringResource(R.string.where_load))
        LoadMeter(pct)
        Text(loadText, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
        Box(
            Modifier
                .fillMaxWidth()
                .background(Burnout.section(NurseSection.PLAN).tint, RoundedCornerShape(14.dp))
                .padding(horizontal = 14.dp, vertical = 12.dp),
        ) {
            Text(takeaway, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Bold)
        }
        if (likeYou != null) NursesLikeYouLine(likeYou)
    }
}

/**
 * "Nurses like you" (docs/NURSE-MAP.md §13): the national survey's share for the user's sex
 * and age, with the small note that it is a group figure, not a prediction.
 */
@Composable
internal fun NursesLikeYouLine(likeYou: NursesLikeYou, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(likeYou.text, style = MaterialTheme.typography.bodyMedium)
        SecondaryText(stringResource(R.string.like_you_note), small = true)
    }
}

@Composable
internal fun LevelChip(level: MapLevel) {
    Box(
        Modifier
            .background(levelBandColor(level), RoundedCornerShape(50))
            .padding(horizontal = 12.dp, vertical = 4.dp),
    ) {
        Text(
            stringResource(R.string.map_level, level.number, level.title),
            style = MaterialTheme.typography.labelLarge,
            fontWeight = FontWeight.Bold,
            color = Burnout.colors.text,
        )
    }
}

@Composable
private fun MeterTitle(text: String) {
    Text(text, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold)
}

/** Places its one child centred on [fraction] of the width, kept inside the edges. */
@Composable
private fun AtFraction(fraction: Float, modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Layout(content, modifier.fillMaxWidth()) { measurables, constraints ->
        val placeable = measurables.single().measure(constraints.copy(minWidth = 0))
        val width = constraints.maxWidth
        val x = (fraction * width - placeable.width / 2f).roundToInt().coerceIn(0, (width - placeable.width).coerceAtLeast(0))
        layout(width, placeable.height) { placeable.place(x, 0) }
    }
}

private val MARKER = 18.dp
private val BAR = 12.dp

/** The marker: a filled circle with a white ring. */
private fun DrawScope.drawMarker(x: Float, fill: Color, ring: Color) {
    val r = MARKER.toPx() / 2
    val cx = x.coerceIn(r, size.width - r)
    val cy = size.height / 2
    drawCircle(Color.Black.copy(alpha = 0.12f), r + 1.dp.toPx(), Offset(cx, cy + 1.dp.toPx()))
    drawCircle(fill, r, Offset(cx, cy))
    drawCircle(ring, r - 1.5.dp.toPx(), Offset(cx, cy), style = Stroke(3.dp.toPx()))
}

/** Meter 1: Steady, Watch, Strained and Heavy, sized by their score ranges. */
@Composable
private fun FeelMeter(raw: Double, score: Int, segment: MapLevel) {
    val fraction = (raw / 100.0).toFloat().coerceIn(0f, 1f)
    val segmentColors = MapLevel.entries.map { levelColor(it) }
    val marker = Burnout.colors.text
    val ring = if (Burnout.isDark) Burnout.colors.background else Color.White
    val allNames = LocalDensity.current.fontScale < ALL_SEGMENT_NAMES_MAX_FONT_SCALE
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        AtFraction(fraction) {
            Text(stringResource(R.string.where_score, score), style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
        }
        Canvas(Modifier.fillMaxWidth().height(MARKER)) {
            val barH = BAR.toPx()
            val y = (size.height - barH) / 2
            val gap = 2.dp.toPx()
            NurseMap.LEVEL_BANDS.forEachIndexed { i, (lo, hi) ->
                val x0 = (lo / 100).toFloat() * size.width + if (i > 0) gap / 2 else 0f
                val x1 = (hi / 100).toFloat() * size.width - if (i < 3) gap / 2 else 0f
                drawRoundRect(segmentColors[i], Offset(x0, y), Size(x1 - x0, barH), CornerRadius(barH / 2))
            }
            drawMarker(fraction * size.width, marker, ring)
        }
        if (allNames) {
            Row(Modifier.fillMaxWidth()) {
                MapLevel.entries.forEachIndexed { i, level ->
                    val (lo, hi) = NurseMap.LEVEL_BANDS[i]
                    val mine = level == segment
                    Text(
                        level.title,
                        modifier = Modifier.weight((hi - lo).toFloat()),
                        textAlign = TextAlign.Center,
                        maxLines = 1,
                        style = MaterialTheme.typography.labelSmall,
                        fontWeight = if (mine) FontWeight.Bold else FontWeight.Normal,
                        color = if (mine) Burnout.colors.text else Burnout.colors.secondaryText,
                    )
                }
            }
        } else {
            AtFraction(fraction) {
                Text(segment.title, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
            }
        }
    }
}

/** Meter 2: lighter to heavier work load, with a marker at the percentile. */
@Composable
private fun LoadMeter(pct: Int) {
    val start = Burnout.section(NurseSection.INSIGHTS).tint
    val end = Burnout.section(NurseSection.TODAY).ink
    val marker = Burnout.colors.text
    val ring = if (Burnout.isDark) Burnout.colors.background else Color.White
    val edge = Burnout.colors.divider
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Canvas(Modifier.fillMaxWidth().height(MARKER)) {
            val barH = BAR.toPx()
            val y = (size.height - barH) / 2
            drawRoundRect(Brush.horizontalGradient(listOf(start, end)), Offset(0f, y), Size(size.width, barH), CornerRadius(barH / 2))
            drawRoundRect(edge, Offset(0f, y), Size(size.width, barH), CornerRadius(barH / 2), style = Stroke(1.dp.toPx()))
            drawMarker(pct / 100f * size.width, marker, ring)
        }
        Row(Modifier.fillMaxWidth()) {
            SecondaryText(stringResource(R.string.where_lighter), Modifier.weight(1f), small = true)
            SecondaryText(stringResource(R.string.where_heavier), small = true)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The tab
// ---------------------------------------------------------------------------------------------

/**
 * "My plan": where you are, the plan, what helps most, where you could be and the map's
 * links. Before the first map: one card that starts the questions.
 */
@Composable
fun MyPlanScreen(
    record: NurseMapRecord,
    today: DayKey,
    onOpenSettings: () -> Unit,
    /** Opens the map questions. */
    onStart: () -> Unit,
    onOpenStep: (PlanStep) -> Unit,
    onScheduleBreak: () -> ZonedDateTime? = { null },
    onSeeAllHelps: () -> Unit = {},
    onSeeDetails: () -> Unit = {},
    onOpenMap: () -> Unit = {},
    onHowItWorks: () -> Unit = {},
    /** "Take the Full check for the most accurate map", after a Quick check. */
    onTakeFullCheck: () -> Unit = {},
    model: NurseMapModel = NurseMapModel.bundled,
    /** Three good things (docs/NURSE-SHIFTS.md part 2); null hides the card. */
    goodThings: GoodThingsRecord? = null,
    onWriteGoodThings: () -> Unit = {},
    onOpenSource: (String) -> Unit = {},
    onSetGoodThingsReminder: (Boolean) -> Boolean = { false },
    onSetGoodThingsReminderTime: (Int, Int) -> Unit = { _, _ -> },
    /** "After a hard shift" in the links card (docs/NURSE-TOOLS.md part 3); null hides the row. */
    onAfterHardShift: (() -> Unit)? = null,
) {
    val latest = record.latest
    val goodThingsCard: @Composable () -> Unit = {
        goodThings?.let {
            GoodThingsCard(it, today, onWriteGoodThings, onOpenSource, onSetGoodThingsReminder, onSetGoodThingsReminderTime)
        }
    }
    NurseTabScreen(
        NurseSection.PLAN,
        title = stringResource(R.string.tab_my_plan),
        subtitle = stringResource(R.string.header_plan_subtitle),
        onOpenSettings = onOpenSettings,
        illustration = Illustration.MAP,
    ) {
        if (latest == null || record.profile == null) {
            BgCard(spacing = 12) {
                Eyebrow(stringResource(R.string.where_title), NurseSection.PLAN)
                SectionTitle(stringResource(R.string.next_step_none_title))
                NurseIllustration(Illustration.MAP, maxHeight = 150.dp)
                Text(stringResource(R.string.plan_empty_line), style = MaterialTheme.typography.bodyLarge)
                PrimaryButton(stringResource(R.string.next_step_start), onStart)
            }
            goodThingsCard()
            WellnessDisclaimer()
            return@NurseTabScreen
        }
        WhereYouAreCard(latest, onTakeFullCheck = onTakeFullCheck, profile = record.profile, previous = record.previousResult, showScore = true)
        if (latest.level == MapLevel.HEAVY) CrisisCard()
        PlanCard(NurseMap.plan(latest.level), onOpenStep, onScheduleBreak)
        goodThingsCard()

        BgCard(spacing = 12) {
            CardHeading(stringResource(R.string.plan_helps_title), stringResource(R.string.plan_see_all), onSeeAllHelps)
            WhatHelpsTopRows(record, 3, model)
        }

        CouldBeCard(record, today, onSeeDetails, model)

        BgCard(spacing = 0) {
            LinkRow(stringResource(R.string.plan_see_full_map), R.drawable.ic_map, onOpenMap)
            CardDivider()
            LinkRow(stringResource(R.string.plan_retake), R.drawable.ic_calendar, onStart, due = record.retakeDue(today))
            CardDivider()
            LinkRow(stringResource(R.string.map_how), R.drawable.ic_sparkle, onHowItWorks)
            onAfterHardShift?.let {
                CardDivider()
                LinkRow(stringResource(R.string.hard_link), R.drawable.ic_heart, it)
            }
        }
        SecondaryText(stringResource(R.string.map_private), small = true)
        WellnessDisclaimer()
    }
}

/** A card's title with a text link on the right ("See all", "See details"). */
@Composable
private fun CardHeading(title: String, link: String, onLink: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        SectionTitle(title, Modifier.weight(1f))
        LinkButton(link, onLink, color = Burnout.section(NurseSection.PLAN).ink)
    }
}

/** "Where you could be": the paywall's small two-line chart and one sentence. */
@Composable
private fun CouldBeCard(record: NurseMapRecord, today: DayKey, onSeeDetails: () -> Unit, model: NurseMapModel) {
    val projection = record.planProjection(model = model) ?: return
    val s0 = NurseMap.rounded(projection.startScore)
    val plan12 = NurseMap.rounded(projection.plan.endScore)
    BgCard(spacing = 10) {
        CardHeading(stringResource(R.string.map_proj_title), stringResource(R.string.plan_see_details), onSeeDetails)
        // SB-02b: the trials' range and the plan's own band, never one number about this user.
        ProjectionHeadline()
        Text(practiceLineText(record.planOrDefault, projection.applied.size), style = MaterialTheme.typography.bodyMedium)
        ProjectionChart(
            projection,
            Modifier.fillMaxWidth(),
            lines = setOf(ProjectionScenarioId.NONE, ProjectionScenarioId.PLAN),
            bandLines = setOf(ProjectionScenarioId.PLAN),
            height = 140.dp,
            description = stringResource(R.string.paywall_plan_chart_cd, s0, plan12),
        )
        SecondaryText(planRangeCaptionText(projection), small = true)
    }
}

/** One of the map's links, with an icon, an optional "Due" chip and a chevron. */
@Composable
private fun LinkRow(text: String, icon: Int, onClick: () -> Unit, due: Boolean = false) {
    val ink = Burnout.section(NurseSection.PLAN).ink
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(vertical = 10.dp)
            .semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(icon, Modifier.size(20.dp), tint = ink)
        Spacer(Modifier.width(12.dp))
        Text(text, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
        if (due) {
            Box(
                Modifier
                    .padding(horizontal = 8.dp)
                    .background(Burnout.section(NurseSection.TODAY).tint, RoundedCornerShape(50))
                    .padding(horizontal = 10.dp, vertical = 2.dp),
            ) {
                Text(
                    stringResource(R.string.plan_due),
                    color = Burnout.section(NurseSection.TODAY).ink,
                    style = MaterialTheme.typography.labelLarge,
                    fontWeight = FontWeight.Bold,
                )
            }
        }
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
    }
}

/** "See details": the full "Where you could be" with its plan controls, from My plan. */
@Composable
fun ProjectionDetailsScreen(
    record: NurseMapRecord,
    onBack: () -> Unit,
    onPlanChange: (NurseMapPlan) -> Unit = {},
    model: NurseMapModel = NurseMapModel.bundled,
) {
    var edited by remember { mutableStateOf<NurseMapPlan?>(null) }
    LaunchedEffect(record.plan) { if (record.plan == edited) edited = null }
    val plan = edited ?: record.planOrDefault
    val latest = record.latest
    val profile = record.profile
    AppScreen(title = null, onBack = onBack) {
        if (latest != null && profile != null) {
            // SB-02: the same score, with its check and date, as the snapshot, paywall and My plan.
            ScoreStoryLines(latest, record.previousResult)
            WhereYouCouldBeCard(profile, latest.cbiScore, plan, onPlanChange = { edited = it; onPlanChange(it) }, model = model)
        }
        WellnessDisclaimer()
    }
}
