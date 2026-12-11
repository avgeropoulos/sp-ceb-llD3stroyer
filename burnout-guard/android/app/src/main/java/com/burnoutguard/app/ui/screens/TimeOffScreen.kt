package com.burnoutguard.app.ui.screens

import android.app.DatePickerDialog
import androidx.compose.foundation.layout.Row
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.TimeOffRange

/**
 * Shiftbloom's Time off (docs/SHIFTBLOOM-TRUST.md SB-10): "From" and "To" (both included),
 * "Save", and "End time off now" while a range is current or coming up. [current] is that range.
 * Days already past can't be picked (pausing them afterwards would rewrite the streak), and a
 * range already under way keeps its start: only its end can change.
 */
@Composable
fun TimeOffScreen(
    current: TimeOffRange?,
    today: DayKey,
    onSave: (DayKey, DayKey) -> Unit,
    onEndNow: () -> Unit,
    onBack: () -> Unit,
) {
    val context = LocalContext.current
    var from by rememberSaveable(current) { mutableStateOf((current?.start ?: today).toString()) }
    var to by rememberSaveable(current) { mutableStateOf((current?.end ?: today.adding(6)).toString()) }
    val start = DayKey.parse(from) ?: today
    val end = DayKey.parse(to) ?: start
    // A range under way started in the past: its start is fixed.
    val startFixed = current != null && current.start < today
    AppScreen(title = stringResource(R.string.settings_time_off_nurse), onBack = onBack) {
        SecondaryText(stringResource(R.string.settings_time_off_footer_nurse))
        BgCard(spacing = 12) {
            DateRow(stringResource(R.string.time_off_from_nurse), start, minDay = today, enabled = !startFixed) { picked ->
                val day = maxOf(picked, today)
                from = day.toString()
                if (DayKey.parse(to)?.let { it < day } != false) to = day.toString()
            }
            DateRow(stringResource(R.string.time_off_to_nurse), end, minDay = maxOf(start, today)) { picked ->
                to = maxOf(picked, start, today).toString()
            }
        }
        PrimaryButton(stringResource(R.string.time_off_save_nurse), {
            onSave(start, if (end < start) start else end)
            onBack()
        })
        if (current != null) {
            LinkButton(stringResource(R.string.time_off_end_now_nurse), {
                onEndNow()
                onBack()
            }, Modifier.align(Alignment.CenterHorizontally))
        }
    }
}

/** A date with its picker, which starts at [minDay]; when not [enabled], just the date. */
@Composable
private fun DateRow(label: String, day: DayKey, minDay: DayKey, enabled: Boolean = true, onPick: (DayKey) -> Unit) {
    val context = LocalContext.current
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(label, style = MaterialTheme.typography.bodyLarge, modifier = Modifier.weight(1f))
        if (enabled) {
            ValueChip(day.mediumDate(), "$label, ${day.mediumDate()}") { pickDialog(context, maxOf(day, minDay), minDay, onPick) }
        } else {
            Text(day.mediumDate(), style = MaterialTheme.typography.titleMedium)
        }
    }
}

private fun pickDialog(context: android.content.Context, initial: DayKey, minDay: DayKey, onPick: (DayKey) -> Unit) {
    val dialog = DatePickerDialog(context, { _, y, m, d -> onPick(DayKey(y, m + 1, d)) }, initial.year, initial.month - 1, initial.day)
    dialog.datePicker.minDate = minDay.date.atStartOfDay(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli()
    dialog.show()
}
