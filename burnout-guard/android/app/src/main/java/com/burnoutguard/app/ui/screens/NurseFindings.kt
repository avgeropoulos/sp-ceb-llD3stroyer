package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseFinding
import com.burnoutguard.core.NurseFindings
import kotlin.math.roundToInt

// Shiftbloom: "Good news" and "Hard truths" from nurse-findings.json. Each card has a
// big number, a plain headline, the detail, an optional small comparison and its source.

@Composable
private fun toneColor(good: Boolean): Color = if (good) Burnout.colors.accent else Burnout.colors.warm

/** The top of "What the research shows": a switch between the two lists, then the cards. */
@Composable
fun NurseFindingsSection(findings: NurseFindings = NurseFindings.bundled) {
    var good by rememberSaveable { mutableStateOf(true) }
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(
            Modifier
                .fillMaxWidth()
                .background(Burnout.colors.card, RoundedCornerShape(14.dp))
                .padding(4.dp)
                .selectableGroup(),
        ) {
            ToneTab(stringResource(R.string.findings_good), selected = good, good = true, modifier = Modifier.weight(1f)) { good = true }
            ToneTab(stringResource(R.string.findings_hard), selected = !good, good = false, modifier = Modifier.weight(1f)) { good = false }
        }
        (if (good) findings.good else findings.hard).forEach { FindingCard(it, good) }
        SecondaryText(findings.note, small = true)
    }
}

@Composable
private fun ToneTab(text: String, selected: Boolean, good: Boolean, modifier: Modifier, onClick: () -> Unit) {
    val color = toneColor(good)
    Box(
        modifier
            .heightIn(min = 48.dp)
            .background(if (selected) color else Color.Transparent, RoundedCornerShape(11.dp))
            .selectable(selected = selected, role = Role.Tab, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text,
            color = if (selected) Burnout.colors.onAccent else Burnout.colors.text,
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center,
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 10.dp),
        )
    }
}

@Composable
fun FindingCard(item: NurseFinding, good: Boolean) {
    val context = LocalContext.current
    val color = toneColor(good)
    Row(
        Modifier
            .fillMaxWidth()
            .height(IntrinsicSize.Min)
            .background(Burnout.colors.card, RoundedCornerShape(18.dp)),
    ) {
        Box(
            Modifier
                .padding(vertical = 18.dp)
                .width(5.dp)
                .fillMaxHeight()
                .background(color, RoundedCornerShape(3.dp)),
        )
        Column(Modifier.padding(start = 13.dp, end = 18.dp, top = 18.dp, bottom = 10.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(
                stringResource(if (good) R.string.findings_good else R.string.findings_hard),
                color = color,
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.Bold,
            )
            Text(item.figure, color = color, fontSize = 34.sp, lineHeight = 38.sp, fontWeight = FontWeight.ExtraBold,
                fontFamily = MaterialTheme.typography.headlineLarge.fontFamily)
            Text(
                item.headline,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.semantics { heading() },
            )
            Text(item.detail, style = MaterialTheme.typography.bodyLarge)
            if (item.compare.isNotEmpty()) FindingBars(item, color)
            LinkButton(item.source, onClick = { openUrl(context, item.url) }, modifier = Modifier.padding(top = 2.dp))
        }
    }
}

@Composable
private fun FindingBars(item: NurseFinding, color: Color) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(top = 4.dp)) {
        SecondaryText(stringResource(R.string.findings_bars_label, (item.compareLabel ?: "").lowercase()), small = true)
        item.compare.forEach { (label, value) ->
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(label, style = MaterialTheme.typography.bodySmall, modifier = Modifier.widthIn(min = 84.dp, max = 110.dp))
                Box(Modifier.weight(1f).height(12.dp).clearAndSetSemantics {}) {
                    Box(
                        Modifier
                            .fillMaxWidth(value.toFloat().coerceIn(0.02f, 1f))
                            .fillMaxHeight()
                            .background(color.copy(alpha = 0.85f), RoundedCornerShape(6.dp)),
                    )
                }
                Text(
                    "${(value * 100).roundToInt()}%",
                    style = MaterialTheme.typography.bodySmall,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.End,
                    modifier = Modifier.widthIn(min = 40.dp),
                )
            }
        }
    }
}

/** Today: one finding a day, good news and hard truths taking turns. Opens the research page. */
@Composable
fun FindingOfTheDayCard(today: DayKey, onOpen: () -> Unit, findings: NurseFindings = NurseFindings.bundled) {
    val (good, item) = findings.ofTheDay(today) ?: return
    val color = toneColor(good)
    BgCard(Modifier.clickable(role = Role.Button, onClickLabel = stringResource(R.string.findings_see_all), onClick = onOpen), spacing = 6) {
        Text(
            stringResource(if (good) R.string.findings_today_good else R.string.findings_today_hard),
            color = color,
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.Bold,
        )
        Text(item.figure, color = color, fontSize = 28.sp, lineHeight = 32.sp, fontWeight = FontWeight.ExtraBold,
            fontFamily = MaterialTheme.typography.headlineLarge.fontFamily)
        Text(item.headline, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
        LinkButton(stringResource(R.string.findings_see_all), onOpen)
    }
}
