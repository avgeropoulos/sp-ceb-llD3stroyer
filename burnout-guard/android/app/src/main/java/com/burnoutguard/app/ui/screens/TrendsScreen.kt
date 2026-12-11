package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.core.NurseMapResult
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.ValueRow
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.oneDecimal
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.whole
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.TrendPattern
import com.burnoutguard.core.TrendReport
import com.burnoutguard.core.WeekReview

enum class Metric(val label: Int, val min: Double, val max: Double) {
    STRAIN(R.string.trends_strain, 0.0, 100.0),
    SLEEP(R.string.today_sleep, 1.0, 5.0),
    ENERGY(R.string.today_energy, 1.0, 5.0),
    MOOD(R.string.today_mood, 1.0, 5.0);

    fun value(checkIn: CheckIn): Double = when (this) {
        STRAIN -> checkIn.strain
        SLEEP -> checkIn.sleep.toDouble()
        ENERGY -> checkIn.energy.toDouble()
        MOOD -> checkIn.mood.toDouble()
    }
}

@Composable
fun TrendsScreen(
    checkIns: List<CheckIn>,
    today: DayKey,
    report: TrendReport,
    weekReview: WeekReview? = null,
    onOpenWeekReview: () -> Unit = {},
    /** Shiftbloom: the "Burnout map" row at the end. */
    showBurnoutMap: Boolean = AppEdition.isNurse,
    burnoutMapLatest: NurseMapResult? = null,
    /** SB-02: the result before [burnoutMapLatest], for the history line. */
    burnoutMapPrevious: NurseMapResult? = null,
    onOpenBurnoutMap: () -> Unit = {},
) {
    AppScreen(title = stringResource(R.string.tab_trends)) {
        TrendsContent(checkIns, today, report, weekReview, onOpenWeekReview, showBurnoutMap, burnoutMapLatest, burnoutMapPrevious, onOpenBurnoutMap)
    }
}

/** The Trends screen without its title (Shiftbloom shows it under Insights). */
@Composable
fun TrendsContent(
    checkIns: List<CheckIn>,
    today: DayKey,
    report: TrendReport,
    weekReview: WeekReview? = null,
    onOpenWeekReview: () -> Unit = {},
    showBurnoutMap: Boolean = AppEdition.isNurse,
    burnoutMapLatest: NurseMapResult? = null,
    /** SB-02: the result before [burnoutMapLatest], for the history line. */
    burnoutMapPrevious: NurseMapResult? = null,
    onOpenBurnoutMap: () -> Unit = {},
) {
    var windowDays by rememberSaveable { mutableIntStateOf(7) }
    var metric by rememberSaveable { mutableStateOf(Metric.STRAIN) }
    val summary = if (windowDays == 7) report.week else report.month
    val entries = checkIns.filter { today.daysSince(it.day) in 0 until windowDays }

    run {
        // PRODUCT-v3: the Sunday recap opens Trends, so this is the first thing seen.
        if (weekReview != null) WeekReviewCard(weekReview, onOpenWeekReview)

        Segmented(
            options = listOf(7 to stringResource(R.string.trends_7_days), 30 to stringResource(R.string.trends_30_days)),
            selected = windowDays,
            onSelect = { windowDays = it },
        )

        if (entries.isEmpty()) {
            Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                SectionTitle(stringResource(R.string.trends_empty_title))
                SecondaryText(stringResource(R.string.trends_empty_body), Modifier.padding(top = 8.dp))
            }
        } else {
            BgCard {
                Segmented(
                    options = Metric.entries.map { it to stringResource(it.label) },
                    selected = metric,
                    onSelect = { metric = it },
                )
                TrendChart(entries, today, windowDays, metric)
                if (metric == Metric.STRAIN) SecondaryText(stringResource(R.string.trends_strain_explained), small = true)
            }

            BgCard(spacing = 10) {
                SectionTitle(pluralStringResource(R.plurals.trends_last_days, windowDays, windowDays))
                ValueRow(stringResource(R.string.trends_check_ins), stringResource(R.string.trends_x_of_y, summary.checkIns, windowDays))
                ValueRow(stringResource(R.string.trends_average_sleep), average(summary.averageSleep))
                ValueRow(stringResource(R.string.trends_average_energy), average(summary.averageEnergy))
                ValueRow(stringResource(R.string.trends_average_mood), average(summary.averageMood))
                ValueRow(
                    stringResource(R.string.trends_downtime_days),
                    stringResource(R.string.trends_x_of_y, summary.downtimeDays, summary.checkIns),
                )
            }

            BgCard(spacing = 10) {
                SectionTitle(stringResource(R.string.trends_noticed))
                val accent = Burnout.colors.accent
                report.patterns.forEach { pattern ->
                    Row(verticalAlignment = Alignment.Top) {
                        Canvas(Modifier.padding(top = 8.dp, end = 10.dp).size(6.dp)) { drawCircle(accent) }
                        Text(describe(pattern), style = MaterialTheme.typography.bodyMedium)
                    }
                }
            }
        }
        if (showBurnoutMap) BurnoutMapRow(burnoutMapLatest, burnoutMapPrevious, onOpenBurnoutMap)
        WellnessDisclaimer()
    }
}

/** Shiftbloom: opens the burnout map, with the latest level when there is one. */
@Composable
private fun BurnoutMapRow(latest: NurseMapResult?, previous: NurseMapResult?, onOpen: () -> Unit) {
    BgCard(
        Modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(role = Role.Button, onClick = onOpen),
        spacing = 4,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(stringResource(R.string.trends_map_row), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                SecondaryText(
                    if (latest == null) stringResource(R.string.map_card_title)
                    else stringResource(R.string.map_card_last, latest.date.shortDate(), latest.level.number, latest.level.title),
                )
                // SB-02: the score with its check and date, and the history line when the previous
                // whole score differs (the map is Shiftbloom's only).
                if (latest != null) {
                    SecondaryText(scoreLineText(latest), small = true)
                    scoreHistoryText(latest, previous)?.let { SecondaryText(it, small = true) }
                }
            }
            DecorativeIcon(R.drawable.ic_chevron_right, tint = Burnout.colors.secondaryText)
        }
    }
}

@Composable
private fun average(value: Double?): String =
    if (value == null) stringResource(R.string.trends_none) else stringResource(R.string.trends_out_of_5, oneDecimal(value))

@Composable
fun describe(pattern: TrendPattern): String = when (pattern) {
    is TrendPattern.PoorSleepStreak -> pluralStringResource(R.plurals.pattern_poor_sleep, pattern.nights, pattern.nights)
    is TrendPattern.LowMoodWeek -> pluralStringResource(R.plurals.pattern_low_mood, pattern.days, pattern.days)
    is TrendPattern.RisingStrain -> stringResource(R.string.pattern_rising)
    is TrendPattern.DecliningRecovery ->
        pluralStringResource(R.plurals.pattern_recovery, pattern.checkIns, pattern.downtimeDays, pattern.checkIns)
    is TrendPattern.StrainAboveBaseline -> stringResource(R.string.pattern_above_baseline)
    is TrendPattern.LowEnergyStreak -> pluralStringResource(R.plurals.pattern_low_energy, pattern.days, pattern.days)
    is TrendPattern.NightShiftRun -> pluralStringResource(R.plurals.pattern_night_run, pattern.nights, pattern.nights)
    is TrendPattern.MissedBreaks -> pluralStringResource(R.plurals.pattern_missed_breaks, pattern.shifts, pattern.missed, pattern.shifts)
    is TrendPattern.LongShiftRun -> pluralStringResource(R.plurals.pattern_long_shifts, pattern.shifts, pattern.shifts)
    TrendPattern.Improving -> stringResource(R.string.pattern_improving)
    TrendPattern.Steady -> stringResource(R.string.pattern_steady)
}

@Composable
fun <T> Segmented(options: List<Pair<T, String>>, selected: T, onSelect: (T) -> Unit, modifier: Modifier = Modifier) {
    SingleChoiceSegmentedButtonRow(modifier.fillMaxWidth()) {
        options.forEachIndexed { index, (value, label) ->
            SegmentedButton(
                selected = value == selected,
                onClick = { onSelect(value) },
                shape = SegmentedButtonDefaults.itemShape(index, options.size),
                icon = {},
                colors = SegmentedButtonDefaults.colors(
                    activeContainerColor = Burnout.currentSection?.tint ?: Burnout.colors.accent.copy(alpha = 0.18f),
                    activeContentColor = Burnout.colors.text,
                    inactiveContainerColor = Burnout.colors.card,
                    inactiveContentColor = Burnout.colors.text,
                    activeBorderColor = Burnout.colors.divider,
                    inactiveBorderColor = Burnout.colors.divider,
                ),
            ) {
                Text(label, maxLines = 2, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Medium)
            }
        }
    }
}

/** A line with points for each check-in in the window. */
@Composable
private fun TrendChart(entries: List<CheckIn>, today: DayKey, windowDays: Int, metric: Metric) {
    val colors = Burnout.colors
    val label = stringResource(metric.label)
    val points = entries.joinToString(" ") { checkIn ->
        val value = metric.value(checkIn)
        "${checkIn.day.shortDate()}: ${value.whole()}."
    }
    val description = stringResource(R.string.trends_chart_cd, label, windowDays, points)
    val first = today.adding(-(windowDays - 1))
    val line = Burnout.currentSection?.ink ?: colors.accent

    Column(Modifier.clearAndSetSemantics { contentDescription = description }) {
        Canvas(Modifier.fillMaxWidth().height(200.dp).padding(vertical = 8.dp)) {
            val span = (windowDays - 1).coerceAtLeast(1)
            fun x(day: DayKey) = size.width * first.let { day.daysSince(it) }.toFloat() / span
            fun y(value: Double) = (size.height * (1 - (value - metric.min) / (metric.max - metric.min))).toFloat()

            // Light guide lines at the bottom, middle and top of the scale.
            listOf(metric.min, (metric.min + metric.max) / 2, metric.max).forEach { level ->
                drawLine(colors.divider, Offset(0f, y(level)), Offset(size.width, y(level)), strokeWidth = 1.dp.toPx())
            }
            val sorted = entries.sortedBy { it.day }
            if (sorted.size > 1) {
                val path = Path()
                sorted.forEachIndexed { index, checkIn ->
                    val px = x(checkIn.day)
                    val py = y(metric.value(checkIn))
                    if (index == 0) path.moveTo(px, py) else path.lineTo(px, py)
                }
                drawPath(path, line, style = Stroke(width = 2.5.dp.toPx()))
            }
            sorted.forEach { checkIn ->
                drawCircle(line, 4.dp.toPx(), Offset(x(checkIn.day), y(metric.value(checkIn))))
            }
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            SecondaryText(first.shortDate(), small = true)
            SecondaryText(today.shortDate(), small = true)
        }
    }
}
