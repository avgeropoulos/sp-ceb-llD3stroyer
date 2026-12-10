package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import java.time.format.TextStyle
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.weekdayLong
import com.burnoutguard.app.ui.weekdayShort
import com.burnoutguard.app.ui.whole
import com.burnoutguard.core.DayTag
import com.burnoutguard.core.EvidenceEntry
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.ProfessionalField
import com.burnoutguard.core.WeekDirection
import com.burnoutguard.core.WeekLevel
import com.burnoutguard.core.WhatIfKind

@Composable
fun OutlookScreen(
    outlook: Outlook,
    savedField: String,
    onHowItWorks: () -> Unit,
    onOpenWhatIf: (WhatIfKind) -> Unit,
    onOpenSource: (String) -> Unit,
    nurse: Boolean = AppEdition.isNurse,
) {
    AppScreen(title = stringResource(R.string.tab_outlook)) {
        OutlookContent(outlook, savedField, onHowItWorks, onOpenWhatIf, onOpenSource, nurse)
    }
}

/** The Outlook screen without its title (Shiftbloom shows it under Insights). */
@Composable
fun OutlookContent(
    outlook: Outlook,
    savedField: String,
    onHowItWorks: () -> Unit,
    onOpenWhatIf: (WhatIfKind) -> Unit,
    onOpenSource: (String) -> Unit,
    nurse: Boolean = AppEdition.isNurse,
    /** Shiftbloom (docs/SHIFTBLOOM-FIRST-WEEK.md E.18): a run of nights or a short gap ahead in My shifts. */
    headsUp: String? = null,
) {
    headsUp?.let { HeadsUpLine(it) }
    SectionTitle(stringResource(R.string.outlook_week_ahead))
    WeekAheadCard(outlook, onHowItWorks)

    SectionTitle(stringResource(R.string.whatif_title), Modifier.padding(top = 8.dp))
    listOf(WhatIfKind.LUNCH, WhatIfKind.DOWNTIME, WhatIfKind.SLEEP, WhatIfKind.BREATHING).forEach { kind ->
        WhatIfCard(stringResource(whatIfTitle(kind, nurse))) { onOpenWhatIf(kind) }
    }

    CareersSection(savedField, onOpenSource, nurse)
    WellnessDisclaimer()
}

/** One line at the top of Outlook, in the Today tint, when My shifts has a hard stretch ahead. */
@Composable
private fun HeadsUpLine(text: String) {
    val colors = Burnout.section(com.burnoutguard.app.ui.theme.NurseSection.TODAY)
    Row(
        Modifier
            .fillMaxWidth()
            .background(colors.tint, RoundedCornerShape(14.dp))
            .semantics(mergeDescendants = true) {}
            .padding(12.dp),
        verticalAlignment = Alignment.Top,
    ) {
        DecorativeIcon(R.drawable.ic_moon, Modifier.padding(top = 2.dp).size(20.dp), tint = colors.ink)
        androidx.compose.foundation.layout.Spacer(Modifier.width(10.dp))
        Text(text, style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.text)
    }
}

@Composable
private fun WhatIfCard(title: String, onClick: () -> Unit) {
    BgCard(
        Modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(role = Role.Button, onClick = onClick),
    ) {
        Row(Modifier.heightIn(min = 24.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(title, modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
            DecorativeIcon(R.drawable.ic_chevron_right, tint = Burnout.colors.secondaryText)
        }
    }
}

@Composable
private fun WeekAheadCard(outlook: Outlook, onHowItWorks: () -> Unit) {
    BgCard {
        when (outlook) {
            is Outlook.NeedMoreData -> {
                Text(
                    stringResource(R.string.outlook_on_its_way),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.semantics { heading() },
                )
                val progress = stringResource(R.string.outlook_progress_cd, outlook.have, outlook.need)
                LinearProgressIndicator(
                    progress = { outlook.have.toFloat() / outlook.need },
                    modifier = Modifier.fillMaxWidth().semantics { contentDescription = progress },
                    color = Burnout.colors.accent,
                    trackColor = Burnout.colors.divider,
                    drawStopIndicator = {},
                )
                Text(pluralStringResource(R.plurals.outlook_need_more, outlook.remaining, outlook.remaining))
            }
            is Outlook.NeedRecentData -> {
                val missing = outlook.need - outlook.have
                Text(pluralStringResource(R.plurals.outlook_need_recent, missing, missing))
            }
            is Outlook.Stale -> Text(stringResource(R.string.outlook_stale))
            is Outlook.Ready -> ReadyOutlook(outlook)
        }
        if (outlook is Outlook.Ready) {
            SecondaryText(stringResource(R.string.outlook_footnote), small = true)
        }
        LinkButton(stringResource(R.string.outlook_how_it_works), onHowItWorks)
    }
}

@Composable
private fun ReadyOutlook(outlook: Outlook.Ready) {
    Text(
        stringResource(
            when (outlook.weekLevel) {
                WeekLevel.STEADY -> R.string.outlook_steady
                WeekLevel.BUILDING -> R.string.outlook_building
                WeekLevel.HEAVY_STRETCH -> R.string.outlook_heavy
            }
        ),
        style = MaterialTheme.typography.titleLarge,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.semantics { heading() },
    )
    SecondaryText(
        stringResource(
            when (outlook.direction) {
                WeekDirection.RISING -> R.string.outlook_rising
                WeekDirection.FLAT -> R.string.outlook_flat
                WeekDirection.EASING -> R.string.outlook_easing
            }
        )
    )

    OutlookChart(outlook)

    Column {
        outlook.days.forEachIndexed { index, day ->
            if (index > 0) CardDivider()
            Row(
                Modifier.fillMaxWidth().padding(vertical = 8.dp).semantics(mergeDescendants = true) {},
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(Modifier.weight(1f)) {
                    Text("${day.day.weekdayLong()}, ${day.day.shortDate()}", style = MaterialTheme.typography.bodyMedium)
                    when (day.tag) {
                        DayTag.LIKELY_HEAVIER -> Text(
                            stringResource(R.string.outlook_likely_heavier),
                            color = Burnout.colors.warm,
                            style = MaterialTheme.typography.labelMedium,
                            fontWeight = FontWeight.SemiBold,
                        )
                        DayTag.POSSIBLY_HEAVIER -> Text(
                            stringResource(R.string.outlook_could_be_heavier),
                            color = Burnout.colors.warm,
                            style = MaterialTheme.typography.labelMedium,
                        )
                        DayTag.NONE -> Unit
                    }
                }
                Column(horizontalAlignment = Alignment.End) {
                    Text(stringResource(R.string.outlook_about, day.expected.whole()), style = MaterialTheme.typography.bodyMedium)
                    SecondaryText(stringResource(R.string.outlook_range, day.low.whole(), day.high.whole()), small = true)
                }
            }
        }
    }

    val expected = outlook.expectedHeavierDays.whole()
    val usual = outlook.usualHeavierDays.whole()
    val heavier = if (expected == 0) {
        stringResource(R.string.outlook_heavier_none)
    } else {
        pluralStringResource(R.plurals.outlook_heavier_some, expected, expected)
    }
    Text(heavier + " " + stringResource(R.string.outlook_typical_week, usual))

    val accuracy = outlook.accuracy
    SecondaryText(
        if (accuracy != null) {
            pluralStringResource(
                R.plurals.outlook_accuracy,
                accuracy.evaluated,
                accuracy.evaluated,
                accuracy.typicalError.whole(),
                (accuracy.within10 * 100).whole(),
            )
        } else {
            stringResource(R.string.outlook_accuracy_none)
        }
    )
}

/** Expected strain per day as a line, the likely range as a band, and the "heavier than usual" line. */
@Composable
private fun OutlookChart(outlook: Outlook.Ready) {
    val colors = Burnout.colors
    val dayLines = outlook.days.map { day ->
        stringResource(R.string.outlook_day_cd, day.day.weekdayLong(), day.expected.whole(), day.low.whole(), day.high.whole())
    }
    val spoken = dayLines.joinToString(" ")
    val thresholdLabel = stringResource(R.string.outlook_threshold_label)

    Column(Modifier.clearAndSetSemantics { contentDescription = spoken }) {
        Box {
            Canvas(Modifier.fillMaxWidth().height(180.dp).padding(top = 8.dp, bottom = 8.dp)) {
                val n = outlook.days.size
                val step = size.width / n
                fun x(i: Int) = step * i + step / 2
                fun y(v: Double) = (size.height * (1 - v / 100.0)).toFloat()

                listOf(0.0, 50.0, 100.0).forEach { level ->
                    drawLine(colors.divider, Offset(0f, y(level)), Offset(size.width, y(level)), 1.dp.toPx())
                }

                val band = Path().apply {
                    outlook.days.forEachIndexed { i, d -> if (i == 0) moveTo(x(i), y(d.high)) else lineTo(x(i), y(d.high)) }
                    for (i in n - 1 downTo 0) lineTo(x(i), y(outlook.days[i].low))
                    close()
                }
                drawPath(band, colors.accent.copy(alpha = 0.18f))

                val ty = y(outlook.threshold)
                drawLine(
                    colors.warm,
                    Offset(0f, ty),
                    Offset(size.width, ty),
                    strokeWidth = 1.5.dp.toPx(),
                    pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 5.dp.toPx())),
                )

                val line = Path().apply {
                    outlook.days.forEachIndexed { i, d -> if (i == 0) moveTo(x(i), y(d.expected)) else lineTo(x(i), y(d.expected)) }
                }
                drawPath(line, colors.accent, style = Stroke(width = 2.5.dp.toPx()))
                outlook.days.forEachIndexed { i, d -> drawCircle(colors.accent, 4.dp.toPx(), Offset(x(i), y(d.expected))) }
            }
        }
        // With very large text, one-letter weekdays keep the labels apart (the rows below spell them out).
        val narrow = LocalDensity.current.fontScale >= 1.5f
        val locale = LocalConfiguration.current.locales[0]
        Row(Modifier.fillMaxWidth()) {
            outlook.days.forEach { day ->
                Text(
                    if (narrow) day.day.date.dayOfWeek.getDisplayName(TextStyle.NARROW, locale) else day.day.weekdayShort(),
                    modifier = Modifier.weight(1f),
                    textAlign = TextAlign.Center,
                    color = colors.secondaryText,
                    style = MaterialTheme.typography.labelSmall,
                    maxLines = 1,
                )
            }
        }
        Row(Modifier.padding(top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            Canvas(Modifier.size(width = 18.dp, height = 2.dp)) {
                drawLine(
                    colors.warm, Offset(0f, size.height / 2), Offset(size.width, size.height / 2), size.height,
                    pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 3.dp.toPx())),
                )
            }
            SecondaryText(thresholdLabel, Modifier.padding(start = 8.dp), small = true)
        }
    }
}

@Composable
fun HowItWorksScreen(onBack: () -> Unit) {
    AppScreen(title = stringResource(R.string.outlook_how_it_works), onBack = onBack) {
        listOf(R.string.how_1, R.string.how_2, R.string.how_3, R.string.how_4, R.string.how_5).forEach {
            Text(stringResource(it), style = MaterialTheme.typography.bodyLarge)
        }
        WellnessDisclaimer()
    }
}

/** Findings about groups of people from published studies. No calculation of any kind. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CareersSection(savedField: String, onOpenSource: (String) -> Unit, nurse: Boolean) {
    val initial = ProfessionalField.fromRawValue(savedField) ?: ProfessionalField.OTHER
    var field by rememberSaveable(savedField) { mutableStateOf(initial) }

    SectionTitle(stringResource(R.string.careers_title), Modifier.padding(top = 8.dp))
    BgCard {
        SecondaryText(stringResource(R.string.careers_intro))
        // Shiftbloom: no field picker, always the Nursing findings.
        if (!nurse) {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ProfessionalField.entries.forEach { option ->
                    FilterChip(
                        selected = option == field,
                        onClick = { field = option },
                        label = { Text(option.rawValue) },
                        modifier = Modifier.heightIn(min = 48.dp),
                        colors = FilterChipDefaults.filterChipColors(
                            selectedContainerColor = Burnout.colors.accent.copy(alpha = 0.18f),
                            selectedLabelColor = Burnout.colors.text,
                        ),
                    )
                }
            }
        }
        val shown = if (nurse) ProfessionalField.NURSING else field
        EvidenceList(EvidenceLibrary.forField(shown.rawValue, "career"), onOpenSource)
    }
}

/** Evidence rows: wording plus "(Author et al., year)", each opening its Sources entry. */
@Composable
fun EvidenceList(entries: List<EvidenceEntry>, onOpenSource: (String) -> Unit) {
    Column {
        entries.forEachIndexed { index, entry ->
            if (index > 0) CardDivider()
            Text(
                stringResource(R.string.source_line, entry.wording, entry.shortSource),
                style = MaterialTheme.typography.bodyMedium,
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 48.dp)
                    .clickable(role = Role.Button) { onOpenSource(entry.id) }
                    .padding(vertical = 10.dp),
            )
        }
    }
}
