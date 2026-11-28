package com.burnoutguard.app.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn

/** The answer to "And a real lunch break, away from work?". */
enum class LunchAnswer { UNANSWERED, YES, NO, DIDNT_WORK }

/** What the check-in flow hands back when the user saves. */
data class CheckInAnswers(
    val sleep: Int,
    val energy: Int,
    val mood: Int,
    val bodySignals: Set<BodySignal>,
    val hadDowntime: Boolean,
    /** Null for "Didn't work yesterday" or no answer. */
    val tookLunchBreak: Boolean?,
)

private const val STEP_COUNT = 5

/** The five morning questions, one per screen. Editing today's check-in starts from the saved answers. */
@Composable
fun CheckInFlowScreen(
    existing: CheckIn?,
    canCancel: Boolean,
    onCancel: () -> Unit,
    onSave: (CheckInAnswers) -> Unit,
) {
    var step by rememberSaveable { mutableIntStateOf(0) }
    var sleep by rememberSaveable { mutableStateOf(existing?.sleep) }
    var energy by rememberSaveable { mutableStateOf(existing?.energy) }
    var mood by rememberSaveable { mutableStateOf(existing?.mood) }
    var signals by rememberSaveable {
        mutableStateOf(existing?.bodySignals.orEmpty().map { it.rawValue }.toSet().toList())
    }
    var downtime by rememberSaveable { mutableStateOf(existing?.hadDowntime) }
    var lunch by rememberSaveable {
        mutableStateOf(
            when (existing?.tookLunchBreak) {
                true -> LunchAnswer.YES
                false -> LunchAnswer.NO
                null -> LunchAnswer.UNANSWERED
            }
        )
    }

    val canAdvance = when (step) {
        0 -> sleep != null
        1 -> energy != null
        2 -> mood != null
        3 -> true
        else -> downtime != null
    }

    fun goBack() {
        if (step == 0) onCancel() else step -= 1
    }

    BackHandler(enabled = step > 0 || canCancel) { goBack() }

    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(horizontal = 24.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        if (step > 0 || canCancel) {
            LinkButton(stringResource(if (step == 0) R.string.cancel else R.string.back), ::goBack)
        }
        val progressDescription = stringResource(R.string.checkin_progress, step + 1, STEP_COUNT)
        LinearProgressIndicator(
            progress = { (step + 1).toFloat() / STEP_COUNT },
            modifier = Modifier.fillMaxWidth().semantics { contentDescription = progressDescription },
            color = Burnout.colors.accent,
            trackColor = Burnout.colors.divider,
            drawStopIndicator = {},
        )

        Column(
            Modifier
                .weight(1f)
                .fillMaxWidth()
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            when (step) {
                0 -> ScaleQuestion(
                    stringResource(R.string.checkin_sleep_title),
                    sleep,
                    listOf(R.string.checkin_sleep_1, R.string.checkin_sleep_2, R.string.checkin_sleep_3, R.string.checkin_sleep_4, R.string.checkin_sleep_5),
                ) { sleep = it }
                1 -> ScaleQuestion(
                    stringResource(R.string.checkin_energy_title),
                    energy,
                    listOf(R.string.checkin_energy_1, R.string.checkin_energy_2, R.string.checkin_energy_3, R.string.checkin_energy_4, R.string.checkin_energy_5),
                ) { energy = it }
                2 -> ScaleQuestion(
                    stringResource(R.string.checkin_mood_title),
                    mood,
                    listOf(R.string.checkin_mood_1, R.string.checkin_mood_2, R.string.checkin_mood_3, R.string.checkin_mood_4, R.string.checkin_mood_5),
                ) { mood = it }
                3 -> {
                    QuestionTitle(stringResource(R.string.checkin_signals_title))
                    SecondaryText(stringResource(R.string.checkin_signals_body))
                    BodySignal.entries.forEach { signal ->
                        val selected = signal.rawValue in signals
                        OptionRow(signal.label, selected, multiSelect = true) {
                            signals = if (selected) signals - signal.rawValue else signals + signal.rawValue
                        }
                    }
                }
                else -> RecoveryStep(
                    downtime = downtime,
                    onDowntime = { downtime = it },
                    lunch = lunch,
                    onLunch = { lunch = it },
                )
            }
        }

        PrimaryButton(
            stringResource(if (step == STEP_COUNT - 1) R.string.checkin_save else R.string.next),
            onClick = {
                if (step < STEP_COUNT - 1) {
                    step += 1
                } else {
                    val s = sleep
                    val e = energy
                    val m = mood
                    val d = downtime
                    if (s != null && e != null && m != null && d != null) {
                        onSave(
                            CheckInAnswers(
                                sleep = s, energy = e, mood = m,
                                bodySignals = signals.mapNotNull(BodySignal::fromRawValue).toSet(),
                                hadDowntime = d,
                                tookLunchBreak = when (lunch) {
                                    LunchAnswer.YES -> true
                                    LunchAnswer.NO -> false
                                    LunchAnswer.DIDNT_WORK, LunchAnswer.UNANSWERED -> null
                                },
                            )
                        )
                    }
                }
            },
            enabled = canAdvance,
            modifier = Modifier.padding(bottom = 8.dp),
        )
    }
}

@Composable
private fun QuestionTitle(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.headlineSmall,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.semantics { heading() },
    )
}

@Composable
private fun ColumnScope.ScaleQuestion(title: String, value: Int?, labels: List<Int>, onSelect: (Int) -> Unit) {
    QuestionTitle(title)
    // Best answer first, like the iOS app.
    labels.withIndex().reversed().forEach { (index, label) ->
        OptionRow(stringResource(label), value == index + 1) { onSelect(index + 1) }
    }
}

/** Screen 5: yesterday's downtime (required) and lunch break (optional). */
@Composable
private fun ColumnScope.RecoveryStep(
    downtime: Boolean?,
    onDowntime: (Boolean) -> Unit,
    lunch: LunchAnswer,
    onLunch: (LunchAnswer) -> Unit,
) {
    QuestionTitle(stringResource(R.string.checkin_recovery_title))
    Text(
        stringResource(R.string.checkin_downtime_question),
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
    )
    SecondaryText(stringResource(R.string.checkin_downtime_helper))
    OptionRow(stringResource(R.string.checkin_yes), downtime == true) { onDowntime(true) }
    OptionRow(stringResource(R.string.checkin_not_really), downtime == false) { onDowntime(false) }

    Text(
        stringResource(R.string.checkin_lunch_question),
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.padding(top = 12.dp).heightIn(min = 24.dp),
    )
    SecondaryText(stringResource(R.string.checkin_lunch_helper))
    // Tapping the selected answer again clears it: the question is optional.
    fun toggle(answer: LunchAnswer) = onLunch(if (lunch == answer) LunchAnswer.UNANSWERED else answer)
    OptionRow(stringResource(R.string.checkin_yes), lunch == LunchAnswer.YES) { toggle(LunchAnswer.YES) }
    OptionRow(stringResource(R.string.checkin_no), lunch == LunchAnswer.NO) { toggle(LunchAnswer.NO) }
    OptionRow(stringResource(R.string.checkin_didnt_work), lunch == LunchAnswer.DIDNT_WORK) { toggle(LunchAnswer.DIDNT_WORK) }
}
