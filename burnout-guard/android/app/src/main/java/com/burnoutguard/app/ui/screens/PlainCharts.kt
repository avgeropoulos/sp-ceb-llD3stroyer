package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.theme.Burnout

/*
 * The two pieces every nurse chart shares (docs/NURSE-MAP.md §11): the bold
 * "What this means for you:" line under the title, and the collapsed "See the numbers"
 * section that holds the technical detail.
 */

/** "What this means for you:" in bold, then the chart's takeaway in plain words. */
@Composable
fun ChartMeaning(text: String, modifier: Modifier = Modifier) {
    val label = stringResource(R.string.chart_meaning)
    Text(
        buildAnnotatedString {
            withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append(label) }
            append(" ")
            append(text)
        },
        style = MaterialTheme.typography.bodyLarge,
        modifier = modifier,
    )
}

/** "See the numbers": closed until tapped, then shows [content]. */
@Composable
fun SeeTheNumbers(modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    var open by rememberSaveable { mutableStateOf(false) }
    val state = stringResource(if (open) R.string.chart_numbers_shown else R.string.chart_numbers_hidden)
    Column(modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp)
                .clickable(role = Role.Button) { open = !open }
                .semantics { stateDescription = state },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                stringResource(R.string.chart_numbers),
                color = Burnout.colors.accent,
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f, fill = false),
            )
            DecorativeIcon(R.drawable.ic_chevron_right, Modifier.padding(start = 4.dp).size(20.dp).rotate(if (open) 90f else 0f))
        }
        if (open) {
            Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp), content = content)
        }
    }
}
