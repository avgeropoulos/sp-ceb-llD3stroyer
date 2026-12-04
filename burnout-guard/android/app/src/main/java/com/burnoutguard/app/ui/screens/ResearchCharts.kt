package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.fullDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapMetaFactor
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.SurveyGroupRate
import java.text.NumberFormat
import java.util.Locale
import kotlin.math.ln

/*
 * "What the research shows" (docs/NURSE-MAP.md §6): six charts drawn from model.json,
 * each with a title, a one-sentence takeaway, its source and a text alternative for
 * screen readers. Shown on "How this works" and from the Library tab.
 */

private fun pct(share: Double) = NurseMap.rounded(share * 100)

// ---------------------------------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------------------------------

/** A chart card: title, takeaway, the drawing (hidden from screen readers), source and text alternative. */
@Composable
private fun ChartCard(title: String, takeaway: String, source: String, alt: String, content: @Composable ColumnScope.() -> Unit) {
    BgCard(spacing = 10) {
        Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
        Text(takeaway, style = MaterialTheme.typography.bodyMedium)
        Column(
            Modifier.fillMaxWidth().padding(vertical = 4.dp).clearAndSetSemantics { contentDescription = alt },
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) { content() }
        SecondaryText(stringResource(R.string.chart_source, source), small = true)
    }
}

/** One horizontal bar: label, bar (scaled to [fraction] of the widest) and value. */
@Composable
fun HBarRow(
    label: String,
    fraction: Float,
    valueText: String,
    highlight: Boolean = false,
    description: String? = null,
    muted: Boolean = false,
) {
    val colors = Burnout.colors
    val barColor = when {
        highlight -> colors.warm
        muted -> colors.accent.copy(alpha = 0.35f)
        else -> colors.accent
    }
    val semantics = if (description != null) Modifier.clearAndSetSemantics { contentDescription = description } else Modifier
    Row(Modifier.fillMaxWidth().then(semantics), verticalAlignment = Alignment.CenterVertically) {
        Text(
            label,
            style = MaterialTheme.typography.bodySmall,
            fontWeight = if (highlight) FontWeight.SemiBold else FontWeight.Normal,
            modifier = Modifier.weight(0.42f).padding(end = 8.dp),
        )
        Box(Modifier.weight(0.58f).heightIn(min = 18.dp), contentAlignment = Alignment.CenterStart) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                val f = fraction.coerceIn(0.02f, 1f)
                Canvas(Modifier.weight(f).height(14.dp)) {
                    drawRoundRect(barColor, cornerRadius = CornerRadius(4.dp.toPx()))
                }
                Text(
                    valueText,
                    style = MaterialTheme.typography.bodySmall,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.padding(start = 6.dp).widthIn(min = 36.dp),
                )
                if (f < 0.999f) Spacer(Modifier.weight(1f - f))
            }
        }
    }
}

@Composable
private fun GroupBars(groups: List<SurveyGroupRate>, label: @Composable (SurveyGroupRate) -> String = { it.label }) {
    val max = groups.maxOf { it.high }
    groups.forEach { g -> HBarRow(label(g), (g.high / max).toFloat(), "${pct(g.high)}%") }
}

@Composable
private fun barsAlt(groups: List<SurveyGroupRate>, label: (SurveyGroupRate) -> String = { it.label }): String =
    stringResource(
        R.string.chart_bars_alt,
        groups.joinToString(". ") { g -> String.format(Locale.US, "%s: %d%%", label(g), pct(g.high)) } + ".",
    )

// ---------------------------------------------------------------------------------------------
// The six charts
// ---------------------------------------------------------------------------------------------

/** All six charts, in order. */
@Composable
fun ResearchCharts(model: NurseMapModel = NurseMapModel.bundled) {
    val survey = stringResource(R.string.chart_survey_source)
    val years = model.prevalence.sortedBy { it.year }

    // 1. By year.
    val yearGroups = years.map { SurveyGroupRate(it.year.toString(), it.n, it.high) }
    ChartCard(
        stringResource(R.string.chart_1_title),
        stringResource(R.string.chart_1_takeaway, pct(years[0].high), pct(years[1].high), pct(years[2].high)),
        survey,
        barsAlt(yearGroups),
    ) { GroupBars(yearGroups) }

    // 2. By age and by years in nursing.
    ChartCard(
        stringResource(R.string.chart_2_title),
        stringResource(R.string.chart_2_takeaway),
        survey,
        stringResource(R.string.chart_2_age) + ". " + barsAlt(model.byAgeGroup) + " " +
            stringResource(R.string.chart_2_years) + ". " + barsAlt(model.byYearsInNursing),
    ) {
        Text(stringResource(R.string.chart_2_age), style = MaterialTheme.typography.labelLarge, color = Burnout.colors.secondaryText)
        GroupBars(model.byAgeGroup)
        Spacer(Modifier.height(6.dp))
        Text(stringResource(R.string.chart_2_years), style = MaterialTheme.typography.labelLarge, color = Burnout.colors.secondaryText)
        GroupBars(model.byYearsInNursing)
    }

    // 3. By weekly hours.
    val hoursLabel = stringResource(R.string.chart_3_hours, "%s")
    val hourName: (SurveyGroupRate) -> String = { String.format(Locale.US, hoursLabel, it.label) }
    ChartCard(
        stringResource(R.string.chart_3_title),
        stringResource(R.string.chart_3_takeaway, pct(model.byWeeklyHours.last().high), pct(model.byWeeklyHours.first().high)),
        survey,
        barsAlt(model.byWeeklyHours, hourName),
    ) { GroupBars(model.byWeeklyHours) { hourName(it) } }

    // 4. Staffing.
    StaffingChart(model)

    // 5. The meta-analysis.
    ForestPlot(model)

    // 6. By setting.
    val settings = model.bySetting
    ChartCard(
        stringResource(R.string.chart_6_title),
        stringResource(R.string.chart_6_takeaway, pct(settings.maxBy { it.high }.high), pct(settings.minBy { it.high }.high)),
        survey,
        barsAlt(settings),
    ) { GroupBars(settings) }
}

/** OR(n) = exp(L(staffing)·(n - 4)) for 4 to 10 patients, with the 95% band from the pooled CI. */
@Composable
private fun StaffingChart(model: NurseMapModel) {
    val f = model.meta("staffing")
    val band = NurseMap.staffingBand(model)
    val colors = Burnout.colors
    val measurer = rememberTextMeasurer()
    val small = TextStyle(fontSize = 11.sp, color = colors.secondaryText)
    val point = stringResource(R.string.chart_4_alt_point)
    val alt = stringResource(
        R.string.chart_4_alt,
        band.joinToString("; ") { String.format(Locale.US, point, it.patients, ratio(it.or), ratio(it.low), ratio(it.high)) } + ".",
    )
    ChartCard(
        stringResource(R.string.chart_4_title),
        stringResource(R.string.chart_4_takeaway, NurseMap.multiplierText(f.or), NurseMap.multiplierText(kotlin.math.exp(f.logOR * 4))),
        stringResource(R.string.chart_4_source, f.k, ratio(f.or), ratio(f.lo), ratio(f.hi)),
        alt,
    ) {
        Text(stringResource(R.string.chart_4_y), style = MaterialTheme.typography.labelMedium, color = colors.secondaryText)
        val yMax = kotlin.math.ceil(band.maxOf { it.high }).coerceAtLeast(2.0)
        Canvas(Modifier.fillMaxWidth().height(200.dp)) {
            val yTicks = (1..yMax.toInt()).map { it to measurer.measure("${it}x", small) }
            val xTicks = band.map { it.patients to measurer.measure("${it.patients}", small) }
            val left = yTicks.maxOf { it.second.size.width } + 12.dp.toPx()
            val bottomPad = xTicks.maxOf { it.second.size.height } + 6.dp.toPx()
            val top = 6.dp.toPx()
            val right = 10.dp.toPx()
            val w = size.width - left - right
            val h = size.height - top - bottomPad
            fun px(n: Int) = left + (n - 4) / 6f * w
            fun py(or: Double) = top + ((1 - (or - 1) / (yMax - 1)) * h).toFloat()
            yTicks.forEach { (v, layout) ->
                val y = py(v.toDouble())
                drawLine(colors.divider, Offset(left, y), Offset(left + w, y), 1.dp.toPx())
                drawText(layout, topLeft = Offset(left - layout.size.width - 4.dp.toPx(), y - layout.size.height / 2f))
            }
            xTicks.forEach { (n, layout) -> drawText(layout, topLeft = Offset(px(n) - layout.size.width / 2f, top + h + 4.dp.toPx())) }
            val area = Path().apply {
                band.forEachIndexed { i, p -> if (i == 0) moveTo(px(p.patients), py(p.high)) else lineTo(px(p.patients), py(p.high)) }
                band.reversed().forEach { p -> lineTo(px(p.patients), py(p.low)) }
                close()
            }
            drawPath(area, colors.accent.copy(alpha = 0.18f))
            val line = Path().apply { band.forEachIndexed { i, p -> if (i == 0) moveTo(px(p.patients), py(p.or)) else lineTo(px(p.patients), py(p.or)) } }
            drawPath(line, colors.accent, style = Stroke(2.5.dp.toPx()))
            band.forEach { p -> drawCircle(colors.accent, 3.5.dp.toPx(), Offset(px(p.patients), py(p.or))) }
            // The value at 8 patients, the takeaway's example.
            band.firstOrNull { it.patients == 8 }?.let { p ->
                val at = Offset(px(8), py(p.or))
                drawCircle(colors.warm, 5.dp.toPx(), at)
                val label = measurer.measure("${ratio(p.or)}x", TextStyle(fontSize = 11.sp, color = colors.text, fontWeight = FontWeight.SemiBold))
                drawText(label, topLeft = Offset(at.x - label.size.width - 6.dp.toPx(), at.y - label.size.height - 2.dp.toPx()))
            }
        }
        Text(stringResource(R.string.chart_4_x), style = MaterialTheme.typography.labelMedium, color = colors.secondaryText, modifier = Modifier.align(Alignment.CenterHorizontally))
        SecondaryText(stringResource(R.string.chart_4_band), small = true)
    }
}

/** The forest plot: each study as a square sized by its weight with its CI whiskers, and the pooled diamond. */
@Composable
private fun ForestPlot(model: NurseMapModel) {
    val colors = Burnout.colors
    val lo = 0.7
    val hi = 3.0
    val study = stringResource(R.string.chart_5_alt_study)
    val pooledText = stringResource(R.string.chart_5_alt_pooled)
    val altParts = model.meta.map { f ->
        f.label + ": " + f.studies.joinToString("; ") { s -> String.format(Locale.US, study, s.label, ratio(s.or), ratio(s.lo), ratio(s.hi)) } +
            "; " + String.format(Locale.US, pooledText, ratio(f.or), ratio(f.lo), ratio(f.hi))
    }
    ChartCard(
        stringResource(R.string.chart_5_title),
        stringResource(R.string.chart_5_takeaway),
        stringResource(R.string.chart_5_source),
        altParts.joinToString(". ") + ".",
    ) {
        model.meta.forEachIndexed { index, f ->
            if (index > 0) CardDivider()
            Text(
                stringResource(R.string.chart_5_factor, f.label, f.k, NurseMap.rounded(f.i2)),
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.SemiBold,
            )
            f.studies.forEach { s -> ForestRow(s.label, s.or, s.lo, s.hi, s.weight, lo, hi, pooled = false, f) }
            ForestRow(stringResource(R.string.chart_5_pooled), f.or, f.lo, f.hi, 1.0, lo, hi, pooled = true, f)
        }
        ForestAxis(lo, hi)
        SecondaryText(stringResource(R.string.chart_5_axis), small = true, modifier = Modifier.align(Alignment.End))
    }
}

private fun logX(v: Double, lo: Double, hi: Double): Float = ((ln(v.coerceIn(lo, hi)) - ln(lo)) / (ln(hi) - ln(lo))).toFloat()

@Composable
private fun ForestRow(label: String, or: Double, ciLo: Double, ciHi: Double, weight: Double, lo: Double, hi: Double, pooled: Boolean, factor: NurseMapMetaFactor) {
    val colors = Burnout.colors
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(
            label,
            style = MaterialTheme.typography.bodySmall,
            fontWeight = if (pooled) FontWeight.SemiBold else FontWeight.Normal,
            modifier = Modifier.weight(0.42f).padding(end = 8.dp),
        )
        Canvas(Modifier.weight(0.58f).height(22.dp)) {
            val w = size.width
            val cy = size.height / 2
            val one = logX(1.0, lo, hi) * w
            drawLine(colors.secondaryText.copy(alpha = 0.6f), Offset(one, 0f), Offset(one, size.height), 1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 3.dp.toPx())))
            val x0 = logX(ciLo, lo, hi) * w
            val x1 = logX(ciHi, lo, hi) * w
            val x = logX(or, lo, hi) * w
            if (pooled) {
                val half = size.height * 0.38f
                val diamond = Path().apply {
                    moveTo(x0, cy); lineTo(x, cy - half); lineTo(x1, cy); lineTo(x, cy + half); close()
                }
                drawPath(diamond, colors.warm)
            } else {
                drawLine(colors.text.copy(alpha = 0.7f), Offset(x0, cy), Offset(x1, cy), 1.5.dp.toPx())
                drawLine(colors.text.copy(alpha = 0.7f), Offset(x0, cy - 4.dp.toPx()), Offset(x0, cy + 4.dp.toPx()), 1.5.dp.toPx())
                drawLine(colors.text.copy(alpha = 0.7f), Offset(x1, cy - 4.dp.toPx()), Offset(x1, cy + 4.dp.toPx()), 1.5.dp.toPx())
                // Area proportional to weight: side from 4dp (tiny weight) to 14dp (all the weight).
                val side = (4 + 10 * kotlin.math.sqrt(weight.coerceIn(0.0, 1.0))).dp.toPx()
                drawRect(colors.accent, Offset(x - side / 2, cy - side / 2), Size(side, side))
            }
        }
    }
}

@Composable
private fun ForestAxis(lo: Double, hi: Double) {
    val colors = Burnout.colors
    val measurer = rememberTextMeasurer()
    val small = TextStyle(fontSize = 11.sp, color = colors.secondaryText)
    Row(Modifier.fillMaxWidth()) {
        Spacer(Modifier.weight(0.42f))
        Canvas(Modifier.weight(0.58f).height(24.dp)) {
            drawLine(colors.divider, Offset(0f, 1.dp.toPx()), Offset(size.width, 1.dp.toPx()), 1.dp.toPx())
            listOf(0.75, 1.0, 1.5, 2.0, 3.0).forEach { v ->
                val x = logX(v, lo, hi) * size.width
                val layout = measurer.measure(if (v % 1.0 == 0.0) "${v.toInt()}" else v.toString(), small)
                drawLine(colors.divider, Offset(x, 0f), Offset(x, 5.dp.toPx()), 1.dp.toPx())
                val left = (x - layout.size.width / 2f).coerceIn(0f, size.width - layout.size.width)
                drawText(layout, topLeft = Offset(left, 6.dp.toPx()))
            }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Screens
// ---------------------------------------------------------------------------------------------

/** "What the research shows", from the Library tab. */
@Composable
fun ResearchChartsScreen(onBack: () -> Unit, model: NurseMapModel = NurseMapModel.bundled) {
    AppScreen(title = stringResource(R.string.library_research), onBack = onBack) {
        SecondaryText(stringResource(R.string.library_research_body))
        NurseFindingsSection()
        SectionTitle(stringResource(R.string.findings_charts_title))
        ResearchCharts(model)
        WellnessDisclaimer()
    }
}

/** "How this works" for the burnout map: the equation, the sources, the honest limits and the charts. */
@Composable
fun BurnoutMapHowScreen(onBack: () -> Unit, model: NurseMapModel = NurseMapModel.bundled) {
    val context = LocalContext.current
    val colors = Burnout.colors
    val count = NumberFormat.getIntegerInstance(Locale.US)
    AppScreen(title = stringResource(R.string.map_how), onBack = onBack) {
        Text(stringResource(R.string.map_how_intro), style = MaterialTheme.typography.bodyLarge)

        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_how_up_title))
            Text(stringResource(R.string.map_how_up_body), style = MaterialTheme.typography.bodyMedium)
            SecondaryText(stringResource(R.string.map_how_line35))
        }

        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_how_across_title))
            Text(stringResource(R.string.map_how_across_body, count.format(model.modelled)), style = MaterialTheme.typography.bodyMedium)
            Text(
                EQUATION,
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                modifier = Modifier
                    .fillMaxWidth()
                    .background(colors.background, RoundedCornerShape(10.dp))
                    .padding(12.dp),
            )
            Text(stringResource(R.string.map_how_offsets), style = MaterialTheme.typography.bodyMedium)
        }

        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_how_levels_title))
            Text(stringResource(R.string.map_how_levels_body), style = MaterialTheme.typography.bodyMedium)
        }

        ProjectionsCard(model)

        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_how_limits_title))
            listOf(R.string.map_how_limit_1, R.string.map_how_limit_2, R.string.map_how_limit_3, R.string.map_how_limit_4).forEach {
                Row(verticalAlignment = Alignment.Top) {
                    val accent = colors.accent
                    Canvas(Modifier.padding(top = 8.dp, end = 10.dp).width(6.dp).height(6.dp)) { drawCircle(accent) }
                    Text(stringResource(it), style = MaterialTheme.typography.bodyMedium)
                }
            }
        }

        SectionTitle(stringResource(R.string.library_research))
        ResearchCharts(model)

        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_how_sources_title))
            Text(
                stringResource(R.string.map_how_survey, model.surveyName, model.surveyPublisher, count.format(model.respondents), count.format(model.modelled)),
                style = MaterialTheme.typography.bodySmall,
            )
            LinkButton(stringResource(R.string.map_how_survey_open), { openUrl(context, model.surveyUrl) })
            SecondaryText(stringResource(R.string.map_how_cbi_source), small = true)
            CardDivider()
            model.meta.flatMap { it.studies }.distinctBy { it.url }.forEach { s ->
                EvidenceLines(s.outcome, s.label, s.where, s.citation, s.url)
            }
            model.interventions.forEach { i -> EvidenceLines(i.wording, i.figure, i.design, i.citation, i.url) }
            val checked = DayKey.parse(model.checkedOn)?.fullDate() ?: model.checkedOn
            SecondaryText(stringResource(R.string.map_how_checked, checked), small = true)
        }
        Spacer(Modifier.width(1.dp))
        WellnessDisclaimer()
    }
}

/** "Projections": the three lines of "Where you could be" in plain words, the assumptions and the sources (docs/NURSE-MAP.md §9). */
@Composable
private fun ProjectionsCard(model: NurseMapModel) {
    val pr = model.projection
    val accent = Burnout.colors.accent
    @Composable
    fun Bullet(text: String) {
        Row(verticalAlignment = Alignment.Top) {
            Canvas(Modifier.padding(top = 8.dp, end = 10.dp).width(6.dp).height(6.dp)) { drawCircle(accent) }
            Text(text, style = MaterialTheme.typography.bodyMedium)
        }
    }
    BgCard(spacing = 10) {
        SectionTitle(stringResource(R.string.map_how_proj_title))
        Text(stringResource(R.string.map_how_proj_intro), style = MaterialTheme.typography.bodyMedium)
        Bullet(stringResource(R.string.map_how_proj_none))
        Bullet(
            stringResource(
                R.string.map_how_proj_program,
                modelNumber(pr.programG), modelNumber(pr.programGLo), modelNumber(pr.programGHi), modelNumber(pr.scoreSD),
            ),
        )
        Bullet(
            stringResource(
                R.string.map_how_proj_plan,
                modelNumber(pr.referenceDaysPerWeek),
                String.format(Locale.US, "%.2f", pr.oddsToEffectSize),
                modelNumber(pr.scoreSD),
            ),
        )
        Text(stringResource(R.string.map_how_proj_assumptions), style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
        listOf(R.string.map_how_proj_assumption_1, R.string.map_how_proj_assumption_2, R.string.map_how_proj_assumption_3).forEach { Bullet(stringResource(it)) }
        Text(stringResource(R.string.map_how_proj_sources), style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
        model.intervention(pr.programSource)?.let { EvidenceBlock(it) }
        EvidenceLines(stringResource(R.string.map_how_proj_sd, modelNumber(pr.scoreSD)), pr.scoreSDSource, null, pr.scoreSDCitation, pr.scoreSDUrl)
        EvidenceLines(stringResource(R.string.map_how_proj_chinn), pr.oddsToEffectSizeSource, null, pr.oddsToEffectSizeCitation, pr.oddsToEffectSizeUrl)
    }
}

/** The work-pattern equation, written out. */
private val EQUATION = """
    p = 1 / (1 + e^(-LP))

    LP = intercept
       + sex + age + age²
       + years in nursing
       + hours up to 40 + hours over 40
       + setting + direct patient care
       + staffing + shift + breaks
""".trimIndent()
