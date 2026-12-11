package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapProjection
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.ProjectionScenario
import com.burnoutguard.core.ProjectionScenarioId
import com.burnoutguard.core.WorkChange

/*
 * "Where you could be" (docs/NURSE-MAP.md §9), on the map below the level card: three
 * lines over the next 12 weeks, a row per line with its week-12 level, the "Your plan"
 * controls and a small map of where each line ends. The numbers are in :core
 * (NurseMapProjection.kt).
 */

/** The look of one line: none dashed, program an outline, plan solid and thicker. */
private enum class LineStyle { DASHED, OUTLINE, SOLID }

private val ProjectionScenarioId.nameRes: Int
    get() = when (this) {
        ProjectionScenarioId.NONE -> R.string.map_proj_none
        ProjectionScenarioId.PROGRAM -> R.string.map_proj_program
        ProjectionScenarioId.PLAN -> R.string.map_proj_plan
    }

private val ProjectionScenarioId.style: LineStyle
    get() = when (this) {
        ProjectionScenarioId.NONE -> LineStyle.DASHED
        ProjectionScenarioId.PROGRAM -> LineStyle.OUTLINE
        ProjectionScenarioId.PLAN -> LineStyle.SOLID
    }

@Composable
private fun ProjectionScenarioId.color(): Color = when (this) {
    ProjectionScenarioId.NONE -> Burnout.colors.secondaryText
    ProjectionScenarioId.PROGRAM -> Burnout.colors.warm
    ProjectionScenarioId.PLAN -> Burnout.colors.accent
}

internal fun workChangeLabel(change: WorkChange): Int = when (change) {
    WorkChange.BREAKS -> R.string.map_proj_change_breaks
    WorkChange.SHIFT -> R.string.map_proj_change_shift
    WorkChange.HOURS -> R.string.map_proj_change_hours
}

/** The card. [plan] is the nurse's choice; every change goes to [onPlanChange] and the chart follows. */
@Composable
fun WhereYouCouldBeCard(
    profile: NurseProfile,
    startScore: Double,
    plan: NurseMapPlan,
    onPlanChange: (NurseMapPlan) -> Unit,
    model: NurseMapModel = NurseMapModel.bundled,
) {
    val projection = NurseMapProjections.project(profile, startScore, plan, model)
    val available = NurseMapProjections.available(profile)
    BgCard(spacing = 12) {
        SectionTitle(stringResource(R.string.map_proj_title))
        SecondaryText(stringResource(R.string.map_proj_intro), small = true)
        // SB-02b: the trials' range, not one number about this user; the plan's own band under the chart.
        ProjectionHeadline()
        Text(practiceLineText(plan, projection.applied.size), style = MaterialTheme.typography.bodyMedium)
        ProjectionChart(projection, Modifier.fillMaxWidth())
        SecondaryText(planRangeCaptionText(projection), small = true)
        projection.scenarios.forEach { scenario ->
            CardDivider()
            ScenarioRow(scenario, projection.startLevel)
        }
        CardDivider()

        // "Your plan": practice days and the work changes this nurse can choose.
        Text(
            stringResource(R.string.map_proj_controls_title),
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        DaysStepper(plan.daysPerWeek) { onPlanChange(plan.withDays(it)) }
        if (available.isNotEmpty()) {
            Text(stringResource(R.string.map_proj_work_title), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            SecondaryText(stringResource(R.string.map_proj_work_note), small = true)
            available.forEach { change ->
                OptionRow(stringResource(workChangeLabel(change)), change in plan.workChanges, multiSelect = true) {
                    onPlanChange(plan.toggling(change))
                }
            }
        }
        CardDivider()

        Text(stringResource(R.string.map_proj_endmap_title), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
        EndPointMap(projection, Modifier.fillMaxWidth())
        SecondaryText(stringResource(R.string.map_proj_endmap_key), small = true)
        SecondaryText(stringResource(R.string.map_proj_disclaimer), small = true)
        SeeTheNumbers { ProjectionNumbers(projection, model) }
    }
}

/** "See the numbers" for the projections: each line's week-12 range, the practice dose and the work points. */
@Composable
private fun ProjectionNumbers(projection: NurseMapProjection, model: NurseMapModel) {
    fun end(s: ProjectionScenario) = s.points.last()
    val program = end(projection.program)
    val plan = end(projection.plan)
    // The band runs from the larger effect (lower score) to the smaller one.
    SecondaryText(
        stringResource(R.string.map_proj_numbers_program, NurseMap.rounded(program.score), NurseMap.rounded(minOf(program.low, program.high)), NurseMap.rounded(maxOf(program.low, program.high))),
        small = true,
    )
    SecondaryText(
        stringResource(R.string.map_proj_numbers_plan, NurseMap.rounded(plan.score), NurseMap.rounded(minOf(plan.low, plan.high)), NurseMap.rounded(maxOf(plan.low, plan.high))),
        small = true,
    )
    val days = NurseMap.rounded(projection.dose * model.projection.referenceDaysPerWeek)
    SecondaryText(
        stringResource(R.string.map_proj_numbers_dose, days, modelNumber(model.projection.referenceDaysPerWeek), NurseMap.rounded(projection.dose * 100)),
        small = true,
    )
    SecondaryText(stringResource(R.string.map_proj_numbers_work, String.format(java.util.Locale.US, "%.1f", projection.workPoints)), small = true)
    SecondaryText(stringResource(R.string.map_proj_numbers_band), small = true)
}

/** One line's row: a sample of the line, its name, "about N by week 12" and its level. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun ScenarioRow(scenario: ProjectionScenario, startLevel: MapLevel) {
    val color = scenario.id.color()
    val style = scenario.id.style
    val card = Burnout.colors.card
    Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.Top) {
        Canvas(Modifier.padding(top = 7.dp).size(width = 30.dp, height = 12.dp).clearAndSetSemantics {}) {
            val y = size.height / 2
            drawSeries(listOf(Offset(0f, y), Offset(size.width, y)), style, color, card)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            // Name and "about N by week 12" share a line when they fit.
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(stringResource(scenario.id.nameRes), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                Text(stringResource(R.string.map_proj_by_week, NurseMap.rounded(scenario.endScore)), style = MaterialTheme.typography.bodyLarge)
            }
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp),
                itemVerticalAlignment = Alignment.CenterVertically,
            ) {
                Box(
                    Modifier
                        .background(levelBandColor(scenario.endLevel), RoundedCornerShape(50))
                        .padding(horizontal = 10.dp, vertical = 3.dp),
                ) {
                    Text(
                        stringResource(R.string.map_level, scenario.endLevel.number, scenario.endLevel.title),
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
                SecondaryText(stringResource(R.string.map_proj_level_change, startLevel.number, scenario.endLevel.number), small = true)
            }
        }
    }
}

/** Practice days a week, 0 to 7, with 48dp buttons. */
@Composable
private fun DaysStepper(days: Int, onChange: (Int) -> Unit) {
    val label = stringResource(R.string.map_proj_days)
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(label, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
        SecondaryText(stringResource(R.string.map_proj_days_note), small = true)
        Row(verticalAlignment = Alignment.CenterVertically) {
            val colors = IconButtonDefaults.filledTonalIconButtonColors(
                containerColor = Burnout.colors.accent.copy(alpha = 0.18f),
                contentColor = Burnout.colors.text,
            )
            val range = NurseMapPlan.DAYS_RANGE
            FilledTonalIconButton(onClick = { onChange(days - 1) }, enabled = days > range.first, colors = colors, modifier = Modifier.size(48.dp)) {
                Icon(painterResource(R.drawable.ic_remove), contentDescription = stringResource(R.string.whatif_decrease, label))
            }
            Text(
                pluralStringResource(R.plurals.map_proj_days_value, days, days),
                // Takes only the room the two buttons leave, so at large text the value wraps and the plus button stays on screen.
                modifier = Modifier.weight(1f, fill = false).padding(horizontal = 8.dp).widthIn(min = 80.dp).semantics { liveRegion = LiveRegionMode.Polite },
                textAlign = TextAlign.Center,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
            )
            FilledTonalIconButton(onClick = { onChange(days + 1) }, enabled = days < range.last, colors = colors, modifier = Modifier.size(48.dp)) {
                Icon(painterResource(R.drawable.ic_add), contentDescription = stringResource(R.string.whatif_increase, label))
            }
        }
    }
}

/** Draws a polyline in one of the three looks. */
private fun DrawScope.drawSeries(points: List<Offset>, style: LineStyle, color: Color, card: Color) {
    if (points.size < 2) return
    val path = Path().apply {
        moveTo(points[0].x, points[0].y)
        points.drop(1).forEach { lineTo(it.x, it.y) }
    }
    when (style) {
        LineStyle.DASHED -> drawPath(
            path, color,
            style = Stroke(2.dp.toPx(), cap = StrokeCap.Butt, pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx()))),
        )
        // Wider than the plan's line, so where the two meet the plan shows inside a warm outline.
        LineStyle.OUTLINE -> {
            drawPath(path, color, style = Stroke(6.5.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
            drawPath(path, card, style = Stroke(3.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
        }
        LineStyle.SOLID -> drawPath(path, color, style = Stroke(4.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
    }
}

/**
 * Weeks 0 to 12 across, score 0 to 100 up, with the level lines at 35, 50 and 75. Each
 * line is labelled at its right end with its week-12 score. Screen readers get the
 * summary sentence instead of the drawing.
 */
@Composable
internal fun ProjectionChart(
    projection: NurseMapProjection,
    modifier: Modifier = Modifier,
    /** The lines to draw (the paywall's small chart has none and plan only). */
    lines: Set<ProjectionScenarioId> = ProjectionScenarioId.entries.toSet(),
    /** False draws the lines without their bands. */
    bands: Boolean = true,
    /** The lines whose band is drawn (SB-02: the plan line only on the snapshot and paywall); null for all of [lines]. */
    bandLines: Set<ProjectionScenarioId>? = null,
    height: Dp = 230.dp,
    /** What screen readers hear instead of the drawing; the three-line summary by default. */
    description: String? = null,
) {
    val colors = Burnout.colors
    val measurer = rememberTextMeasurer()
    val summary = description ?: stringResource(
        R.string.map_proj_summary,
        NurseMap.rounded(projection.startScore),
        NurseMap.rounded(projection.program.endScore),
        NurseMap.rounded(projection.plan.endScore),
    )
    val shown = projection.scenarios.filter { it.id in lines }
    val lineColors = projection.scenarios.associate { it.id to it.id.color() }
    val small = TextStyle(fontSize = 11.sp, color = colors.secondaryText)
    // Lighter than the other numbers, but still at least 4.5:1 on the card.
    val zoneStyle = TextStyle(fontSize = 11.sp, color = colors.secondaryText.copy(alpha = 0.9f))
    val horizon = projection.none.points.last().week

    Column(modifier.clearAndSetSemantics { contentDescription = summary }) {
        Text(stringResource(R.string.map_proj_axis_score), style = MaterialTheme.typography.labelMedium, color = colors.secondaryText)
        Canvas(Modifier.fillMaxWidth().height(height).padding(top = 6.dp)) {
            val yTicks = listOf(0, 35, 50, 75, 100).map { it to measurer.measure("$it", if (it in listOf(35, 50, 75)) zoneStyle else small) }
            val xTicks2 = (0..horizon step 2).map { it to measurer.measure("$it", small) }
            val endStyle = { c: Color -> TextStyle(fontSize = 12.sp, color = c, fontWeight = FontWeight.Bold) }
            val endLabels = shown.map { s -> s to measurer.measure("${NurseMap.rounded(s.endScore)}", endStyle(lineColors.getValue(s.id))) }
            val left = yTicks.maxOf { it.second.size.width } + 8.dp.toPx()
            val right = endLabels.maxOf { it.second.size.width } + 10.dp.toPx()
            val top = (endLabels.maxOf { it.second.size.height } / 2f).coerceAtLeast(4.dp.toPx())
            val w = size.width - left - right
            // Every 2 weeks when the numbers fit (large text gets every 4).
            val xTicks = if (xTicks2.maxOf { it.second.size.width } * 1.8f < 2f / horizon * w) xTicks2 else xTicks2.filter { it.first % 4 == 0 }
            val bottomPad = xTicks.maxOf { it.second.size.height } + 6.dp.toPx()
            val h = size.height - top - bottomPad
            fun px(week: Int) = left + week.toFloat() / horizon * w
            fun py(score: Double) = top + ((1 - score.coerceIn(0.0, 100.0) / 100) * h).toFloat()

            // The frame, the level lines and the ticks.
            drawLine(colors.divider, Offset(left, top + h), Offset(left + w, top + h), 1.dp.toPx())
            drawLine(colors.divider, Offset(left, top), Offset(left, top + h), 1.dp.toPx())
            listOf(35.0, 50.0, 75.0).forEach { s ->
                drawLine(
                    colors.divider, Offset(left, py(s)), Offset(left + w, py(s)), 1.dp.toPx(),
                    pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 3.dp.toPx())),
                )
            }
            yTicks.forEach { (s, layout) ->
                drawText(layout, topLeft = Offset(left - layout.size.width - 5.dp.toPx(), py(s.toDouble()) - layout.size.height / 2f))
            }
            xTicks.forEach { (wk, layout) ->
                drawText(layout, topLeft = Offset(px(wk) - layout.size.width / 2f, top + h + 4.dp.toPx()))
            }

            // Bands first (program, then plan), then the lines on top.
            listOf(projection.program to colors.warm.copy(alpha = 0.16f), projection.plan to colors.accent.copy(alpha = 0.16f))
                .filter { bands && it.first.id in lines && (bandLines == null || it.first.id in bandLines) }
                .forEach { (s, fill) ->
                val band = Path().apply {
                    s.points.forEachIndexed { i, p -> if (i == 0) moveTo(px(p.week), py(p.high)) else lineTo(px(p.week), py(p.high)) }
                    s.points.reversed().forEach { p -> lineTo(px(p.week), py(p.low)) }
                    close()
                }
                drawPath(band, fill)
            }
            shown.forEach { s ->
                drawSeries(s.points.map { Offset(px(it.week), py(it.score)) }, s.id.style, lineColors.getValue(s.id), colors.card)
            }

            // Each line's week-12 score at its right end, nudged apart when they would touch.
            val placed = endLabels.map { (s, layout) -> Triple(s, layout, py(s.endScore)) }.sortedBy { it.third }
            val centres = placed.map { it.third }.toMutableList()
            for (i in 1 until centres.size) {
                val gap = (placed[i - 1].second.size.height + placed[i].second.size.height) / 2f
                if (centres[i] - centres[i - 1] < gap) centres[i] = centres[i - 1] + gap
            }
            // Keep the lowest label inside the drawing; push the others up if needed.
            val overflow = centres.last() + placed.last().second.size.height / 2f - size.height
            if (overflow > 0) for (i in centres.indices) centres[i] -= overflow
            placed.forEachIndexed { i, (_, layout, _) ->
                drawText(layout, topLeft = Offset(left + w + 6.dp.toPx(), centres[i] - layout.size.height / 2f))
            }
        }
        Text(
            stringResource(R.string.map_proj_axis_weeks),
            style = MaterialTheme.typography.labelMedium,
            color = colors.secondaryText,
            modifier = Modifier.align(Alignment.CenterHorizontally).padding(top = 2.dp),
        )
    }
}

/**
 * A small copy of the map with today's dot and where each line ends at week 12: a dashed
 * ring for nothing changing (it stays put), an open ring for a typical program and a
 * filled dot for the plan (which moves across with the work changes).
 */
@Composable
private fun EndPointMap(projection: NurseMapProjection, modifier: Modifier = Modifier) {
    val colors = Burnout.colors
    val bandColors = MapLevel.entries.map { levelBandColor(it) }
    val todayColor = levelColor(projection.startLevel)
    val description = stringResource(
        R.string.map_proj_endmap_cd,
        NurseMap.rounded(projection.none.endScore), NurseMap.rounded(projection.none.percentile),
        NurseMap.rounded(projection.program.endScore), NurseMap.rounded(projection.program.percentile),
        NurseMap.rounded(projection.plan.endScore), NurseMap.rounded(projection.plan.percentile),
    )
    val median = NurseMap.MAP_MEDIAN_PERCENTILE
    Canvas(modifier.height(150.dp).clearAndSetSemantics { contentDescription = description }) {
        val pad = 14.dp.toPx()
        val w = size.width - 2 * pad
        val h = size.height - 2 * pad
        fun px(pct: Double) = pad + (pct.coerceIn(0.0, 100.0) / 100 * w).toFloat()
        fun py(score: Double) = pad + ((1 - score.coerceIn(0.0, 100.0) / 100) * h).toFloat()
        NurseMap.LEVEL_BANDS.forEachIndexed { i, (lo, hi) ->
            drawRect(bandColors[i], Offset(pad, py(hi)), Size(w, py(lo) - py(hi)))
        }
        drawRect(colors.divider, Offset(pad, pad), Size(w, h), style = Stroke(1.dp.toPx()))
        val mx = px(median)
        drawLine(
            colors.text.copy(alpha = 0.4f), Offset(mx, pad), Offset(mx, pad + h), 1.dp.toPx(),
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 4.dp.toPx())),
        )

        val today = Offset(px(projection.none.percentile), py(projection.startScore))
        val program = Offset(px(projection.program.percentile), py(projection.program.endScore))
        val plan = Offset(px(projection.plan.percentile), py(projection.plan.endScore))
        val arrow = colors.text.copy(alpha = 0.35f)
        drawArrow(today, program, 8.dp.toPx(), 11.dp.toPx(), arrow)
        drawArrow(today, plan, 8.dp.toPx(), 9.dp.toPx(), arrow)

        // If nothing changes: a dashed ring around today's dot.
        drawCircle(
            colors.secondaryText, 12.dp.toPx(), today,
            style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 3.dp.toPx()))),
        )
        drawCircle(todayColor, 5.dp.toPx(), today)
        drawCircle(colors.card, 5.dp.toPx(), today, style = Stroke(1.5.dp.toPx()))
        // A typical program: an open ring (wide enough to show around the plan's dot).
        drawCircle(colors.warm, 9.dp.toPx(), program, style = Stroke(2.5.dp.toPx()))
        // Your plan: filled.
        drawCircle(colors.accent, 6.dp.toPx(), plan)
        drawCircle(colors.card, 6.dp.toPx(), plan, style = Stroke(1.5.dp.toPx()))
    }
}

/** "-0.71", "22.28": a model number as written in model.json. */
internal fun modelNumber(value: Double): String = value.toBigDecimal().stripTrailingZeros().toPlainString()
