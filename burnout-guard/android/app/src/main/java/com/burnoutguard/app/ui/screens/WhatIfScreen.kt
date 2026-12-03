package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.DayChoice
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.directShareText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.whole
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.WhatIf
import com.burnoutguard.core.WhatIfKind
import com.burnoutguard.core.WhatIfSource
import kotlin.math.min

fun whatIfTitle(kind: WhatIfKind, nurse: Boolean = AppEdition.isNurse): Int = when (kind) {
    WhatIfKind.LUNCH -> if (nurse) R.string.whatif_lunch_nurse else R.string.whatif_lunch
    WhatIfKind.DOWNTIME -> R.string.whatif_downtime
    WhatIfKind.SLEEP -> R.string.whatif_sleep
    WhatIfKind.BREATHING -> R.string.whatif_breathing
}

private fun evidenceTag(kind: WhatIfKind): String = when (kind) {
    WhatIfKind.LUNCH -> "whatif:lunch"
    WhatIfKind.DOWNTIME -> "whatif:downtime"
    WhatIfKind.SLEEP -> "whatif:sleep"
    WhatIfKind.BREATHING -> "whatif:breathing"
}

@Composable
fun WhatIfScreen(
    kind: WhatIfKind,
    result: WhatIf?,
    choice: DayChoice,
    onCurrentChange: (Int) -> Unit,
    onTargetChange: (value: Int, currentShown: Int) -> Unit,
    onOpenSource: (String) -> Unit,
    onBack: () -> Unit,
    nurse: Boolean = AppEdition.isNurse,
) {
    AppScreen(title = stringResource(whatIfTitle(kind, nurse)), onBack = onBack) {
        val ready = result as? WhatIf.Ready
        Text(
            when (kind) {
                WhatIfKind.LUNCH -> stringResource(
                    if (nurse) R.string.whatif_lunch_description_nurse else R.string.whatif_lunch_description
                )
                WhatIfKind.DOWNTIME -> stringResource(R.string.whatif_downtime_description)
                WhatIfKind.BREATHING -> stringResource(R.string.whatif_breathing_description)
                WhatIfKind.SLEEP -> stringResource(
                    if (ready?.sleepStep == 1.0) R.string.whatif_sleep_one_point else R.string.whatif_sleep_little
                )
            },
            style = MaterialTheme.typography.bodyLarge,
        )

        // Steppers for the habit and downtime scenarios, once the engine knows the starting point.
        if (kind != WhatIfKind.SLEEP && (ready != null || result == WhatIf.AlreadyEveryDay)) {
            val current = choice.current ?: ready?.currentDays ?: ready?.defaultCurrentDays ?: 7
            val target = (choice.target ?: ready?.targetDays ?: min(7, current + 2)).coerceAtLeast(current)
            // Nurse Burnout Guard counts meal breaks by shift, not by day.
            val byShift = nurse && kind == WhatIfKind.LUNCH
            BgCard {
                Stepper(
                    stringResource(if (byShift) R.string.whatif_shifts_now_nurse else R.string.whatif_days_now),
                    current, 0..7,
                ) { onCurrentChange(it) }
                Stepper(
                    stringResource(if (byShift) R.string.whatif_shifts_aim_nurse else R.string.whatif_days_aim),
                    target, current..7,
                ) { onTargetChange(it, current) }
            }
        }

        when (result) {
            null -> Unit
            is WhatIf.Ready -> ReadyCard(kind, result)
            is WhatIf.NeedMoreData -> StatusCard(stringResource(R.string.whatif_need_more_data, result.have))
            is WhatIf.Stale -> StatusCard(stringResource(R.string.whatif_stale))
            is WhatIf.NeedMoreOfEach -> StatusCard(stringResource(R.string.whatif_need_each, result.haveWith, result.haveWithout))
            is WhatIf.NeedMoreHistory -> StatusCard(stringResource(R.string.whatif_need_history, result.have))
            is WhatIf.NeedMoreVariety -> StatusCard(stringResource(R.string.whatif_need_variety, result.have))
            WhatIf.AlreadyEveryDay -> StatusCard(stringResource(R.string.whatif_every_day))
            WhatIf.AlreadyAtTop -> StatusCard(stringResource(R.string.whatif_at_top))
            is WhatIf.NoClearPattern -> StatusCard(stringResource(R.string.whatif_no_pattern))
        }

        val evidence = EvidenceLibrary.tagged(evidenceTag(kind))
        if (evidence.isNotEmpty()) {
            SectionTitle(stringResource(R.string.whatif_research_found), Modifier.padding(top = 8.dp))
            BgCard { EvidenceList(evidence, onOpenSource) }
        }
        WellnessDisclaimer()
    }
}

@Composable
private fun StatusCard(text: String) {
    BgCard { Text(text, style = MaterialTheme.typography.bodyLarge) }
}

@Composable
private fun ReadyCard(kind: WhatIfKind, r: WhatIf.Ready) {
    BgCard(Modifier.semantics { liveRegion = LiveRegionMode.Polite }) {
        Text(stringResource(R.string.whatif_average_now, r.averageNow.whole()), style = MaterialTheme.typography.bodyLarge)
        Text(
            stringResource(
                R.string.whatif_average_after,
                r.averageAfter.whole(),
                r.averageAfterLow.whole(),
                r.averageAfterHigh.whole(),
            ),
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
        )
        Text(
            stringResource(R.string.whatif_heavier, r.heavierNow.whole(), r.heavierAfter.whole()),
            style = MaterialTheme.typography.bodyLarge,
        )
        SecondaryText(
            when (r.source) {
                WhatIfSource.RESEARCH -> stringResource(R.string.whatif_source_research)
                WhatIfSource.RESEARCH_PLUS_YOURS ->
                    pluralStringResource(R.plurals.whatif_source_research_plus_yours, r.n1 + r.n0, r.n1 + r.n0)
                WhatIfSource.YOURS -> stringResource(R.string.whatif_source_yours)
            }
        )
        if (kind == WhatIfKind.LUNCH || kind == WhatIfKind.BREATHING) {
            SecondaryText(stringResource(R.string.whatif_research_note), small = true)
        }
        val direct = r.directShare
        if ((kind == WhatIfKind.DOWNTIME || kind == WhatIfKind.SLEEP) && direct != null) {
            SecondaryText(stringResource(R.string.whatif_direct_share, directShareText(direct)), small = true)
        }
        SecondaryText(stringResource(R.string.whatif_estimate_note), small = true)
    }
}

/** A labelled 0 to 7 stepper with 48dp buttons. */
@Composable
private fun Stepper(label: String, value: Int, range: IntRange, onChange: (Int) -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(label, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
        val colors = IconButtonDefaults.filledTonalIconButtonColors(
            containerColor = Burnout.colors.accent.copy(alpha = 0.18f),
            contentColor = Burnout.colors.text,
        )
        FilledTonalIconButton(onClick = { onChange(value - 1) }, enabled = value > range.first, colors = colors) {
            Icon(painterResource(R.drawable.ic_remove), contentDescription = stringResource(R.string.whatif_decrease, label))
        }
        Text(
            "$value",
            modifier = Modifier.widthIn(min = 36.dp).semantics { liveRegion = LiveRegionMode.Polite },
            textAlign = TextAlign.Center,
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
        )
        FilledTonalIconButton(onClick = { onChange(value + 1) }, enabled = value < range.last, colors = colors) {
            Icon(painterResource(R.drawable.ic_add), contentDescription = stringResource(R.string.whatif_increase, label))
        }
    }
}
