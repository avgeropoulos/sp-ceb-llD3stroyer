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
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType

/** The answer to "And a real lunch break, away from work?". */
enum class LunchAnswer { UNANSWERED, YES, NO, DIDNT_WORK }

/** What the check-in flow hands back when the user saves. */
data class CheckInAnswers(
    val sleep: Int,
    val energy: Int,
    val mood: Int,
    val bodySignals: Set<BodySignal>,
    val hadDowntime: Boolean,
    /** Null for "Didn't work yesterday" or no answer. In Shiftbloom: the meal break on yesterday's shift. */
    val tookLunchBreak: Boolean?,
    /** Shiftbloom only; null in Burnout Guard. */
    val shift: ShiftType? = null,
    /** Null for a day off or no answer. */
    val shiftLength: ShiftLength? = null,
    /** Null for a day off or no answer. */
    val stayedLate: Boolean? = null,
)

/**
 * The morning questions, one per screen. Editing today's check-in starts from the saved answers.
 *
 * Burnout Guard: five steps, the last with downtime and the optional lunch question.
 * Shiftbloom ([nurse]): six steps. Step 5 is "Yesterday's shift"; step 6 asks
 * only about downtime, because the meal break was asked on step 5 (docs/PRODUCT-nurse.md).
 */
@Composable
fun CheckInFlowScreen(
    existing: CheckIn?,
    canCancel: Boolean,
    onCancel: () -> Unit,
    nurse: Boolean = AppEdition.isNurse,
    /** Shiftbloom: yesterday's shift from My shifts, preselected when there is no saved answer. */
    scheduledShift: ShiftType? = null,
    /** Shiftbloom: yesterday's shift length band from My shifts' times (docs/SHIFTBLOOM-FIRST-WEEK.md B.7). */
    scheduledLength: ShiftLength? = null,
    /**
     * Shiftbloom: when today's mood is the lowest, the last step links to "After a hard
     * shift" (docs/NURSE-TOOLS.md part 3). It gets the answers when they are complete (to save
     * first), or null. Null hides the link.
     */
    onHardShift: ((CheckInAnswers?) -> Unit)? = null,
    onSave: (CheckInAnswers) -> Unit,
) {
    val stepCount = if (nurse) 6 else 5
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
    // Shiftbloom: yesterday's shift. Raw values, so they survive a rotation.
    var shift by rememberSaveable {
        mutableStateOf(existing?.shift?.rawValue ?: scheduledShift?.takeIf { nurse && it != ShiftType.OFF }?.rawValue)
    }
    var shiftLength by rememberSaveable {
        mutableStateOf(
            existing?.shiftLength?.rawValue
                ?: scheduledLength?.takeIf { nurse && existing?.shift == null && scheduledShift != null && scheduledShift != ShiftType.OFF }?.rawValue,
        )
    }
    var mealBreak by rememberSaveable { mutableStateOf(existing?.tookLunchBreak) }
    var stayedLate by rememberSaveable { mutableStateOf(existing?.stayedLate) }

    val canAdvance = when (step) {
        0 -> sleep != null
        1 -> energy != null
        2 -> mood != null
        3 -> true
        4 -> if (nurse) shift != null else downtime != null
        else -> downtime != null
    }

    fun goBack() {
        if (step == 0) onCancel() else step -= 1
    }

    /** Everything answered, ready to save, or null while a required answer is missing. */
    fun answers(): CheckInAnswers? {
        val s = sleep
        val e = energy
        val m = mood
        val d = downtime
        if (s == null || e == null || m == null || d == null) return null
        val bodySignals = signals.mapNotNull(BodySignal::fromRawValue).toSet()
        return if (nurse) {
            val worked = ShiftType.fromRawValue(shift)
            val onShift = worked != null && worked != ShiftType.OFF
            CheckInAnswers(
                sleep = s, energy = e, mood = m,
                bodySignals = bodySignals,
                hadDowntime = d,
                tookLunchBreak = if (onShift) mealBreak else null,
                shift = worked,
                shiftLength = if (onShift) ShiftLength.fromRawValue(shiftLength) else null,
                stayedLate = if (onShift) stayedLate else null,
            )
        } else {
            CheckInAnswers(
                sleep = s, energy = e, mood = m,
                bodySignals = bodySignals,
                hadDowntime = d,
                tookLunchBreak = when (lunch) {
                    LunchAnswer.YES -> true
                    LunchAnswer.NO -> false
                    LunchAnswer.DIDNT_WORK, LunchAnswer.UNANSWERED -> null
                },
            )
        }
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
        val progressDescription = stringResource(R.string.checkin_progress, step + 1, stepCount)
        LinearProgressIndicator(
            progress = { (step + 1).toFloat() / stepCount },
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
                4 -> if (nurse) {
                    ShiftStep(
                        shift = ShiftType.fromRawValue(shift),
                        onShift = { chosen ->
                            shift = chosen.rawValue
                            // A day off has no length, meal break or staying late.
                            if (chosen == ShiftType.OFF) {
                                shiftLength = null
                                mealBreak = null
                                stayedLate = null
                            }
                        },
                        length = ShiftLength.fromRawValue(shiftLength),
                        onLength = { shiftLength = it?.rawValue },
                        mealBreak = mealBreak,
                        onMealBreak = { mealBreak = it },
                        stayedLate = stayedLate,
                        onStayedLate = { stayedLate = it },
                    )
                } else {
                    RecoveryStep(
                        downtime = downtime,
                        onDowntime = { downtime = it },
                        lunch = lunch,
                        onLunch = { lunch = it },
                    )
                }
                else -> {
                    RecoveryStep(
                        downtime = downtime,
                        onDowntime = { downtime = it },
                        lunch = lunch,
                        onLunch = { lunch = it },
                        showLunch = !nurse,
                    )
                    // The lowest mood answer: a gentle link to "After a hard shift".
                    if (nurse && mood == CheckIn.SCALE.first && onHardShift != null) {
                        LinkButton(
                            stringResource(R.string.hard_checkin_link),
                            { onHardShift(answers()) },
                            color = Burnout.section(NurseSection.TODAY).ink,
                        )
                    }
                }
            }
        }

        PrimaryButton(
            stringResource(if (step == stepCount - 1) R.string.checkin_save else R.string.next),
            onClick = {
                if (step < stepCount - 1) {
                    step += 1
                } else {
                    answers()?.let(onSave)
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

/**
 * The last screen: yesterday's downtime (required) and lunch break (optional).
 * Shiftbloom leaves the lunch question out ([showLunch] false).
 */
@Composable
private fun ColumnScope.RecoveryStep(
    downtime: Boolean?,
    onDowntime: (Boolean) -> Unit,
    lunch: LunchAnswer,
    onLunch: (LunchAnswer) -> Unit,
    showLunch: Boolean = true,
) {
    QuestionTitle(stringResource(R.string.checkin_recovery_title))
    Text(
        stringResource(R.string.checkin_downtime_question),
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.semantics { heading() },
    )
    SecondaryText(stringResource(R.string.checkin_downtime_helper))
    OptionRow(stringResource(R.string.checkin_yes), downtime == true) { onDowntime(true) }
    OptionRow(stringResource(R.string.checkin_not_really), downtime == false) { onDowntime(false) }
    if (!showLunch) return

    Text(
        stringResource(R.string.checkin_lunch_question),
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.padding(top = 12.dp).heightIn(min = 24.dp).semantics { heading() },
    )
    SecondaryText(stringResource(R.string.checkin_lunch_helper))
    // Tapping the selected answer again clears it: the question is optional.
    fun toggle(answer: LunchAnswer) = onLunch(if (lunch == answer) LunchAnswer.UNANSWERED else answer)
    OptionRow(stringResource(R.string.checkin_yes), lunch == LunchAnswer.YES) { toggle(LunchAnswer.YES) }
    OptionRow(stringResource(R.string.checkin_no), lunch == LunchAnswer.NO) { toggle(LunchAnswer.NO) }
    OptionRow(stringResource(R.string.checkin_didnt_work), lunch == LunchAnswer.DIDNT_WORK) { toggle(LunchAnswer.DIDNT_WORK) }
}

/**
 * Shiftbloom, screen 5: "Yesterday's shift". The shift is required; once a
 * shift was worked, three optional questions follow. Tapping a selected optional
 * answer again clears it.
 */
@Composable
private fun ColumnScope.ShiftStep(
    shift: ShiftType?,
    onShift: (ShiftType) -> Unit,
    length: ShiftLength?,
    onLength: (ShiftLength?) -> Unit,
    mealBreak: Boolean?,
    onMealBreak: (Boolean?) -> Unit,
    stayedLate: Boolean?,
    onStayedLate: (Boolean?) -> Unit,
) {
    QuestionTitle(stringResource(R.string.checkin_shift_title))
    SubQuestion(stringResource(R.string.checkin_shift_question), first = true)
    listOf(
        ShiftType.OFF to R.string.checkin_shift_off,
        ShiftType.DAY to R.string.checkin_shift_day,
        ShiftType.EVENING to R.string.checkin_shift_evening,
        ShiftType.NIGHT to R.string.checkin_shift_night,
    ).forEach { (type, label) ->
        OptionRow(stringResource(label), shift == type) { onShift(type) }
    }
    if (shift == null || shift == ShiftType.OFF) return

    SubQuestion(stringResource(R.string.checkin_shift_length_question))
    SecondaryText(stringResource(R.string.checkin_shift_helper))
    listOf(
        ShiftLength.UP_TO_8 to R.string.checkin_shift_length_8,
        ShiftLength.ABOUT_10 to R.string.checkin_shift_length_10,
        ShiftLength.TWELVE_PLUS to R.string.checkin_shift_length_12,
    ).forEach { (value, label) ->
        OptionRow(stringResource(label), length == value) { onLength(if (length == value) null else value) }
    }

    SubQuestion(stringResource(R.string.checkin_meal_break_question))
    YesNo(mealBreak, onMealBreak)

    SubQuestion(stringResource(R.string.checkin_stayed_late_question))
    YesNo(stayedLate, onStayedLate)
}

@Composable
private fun SubQuestion(text: String, first: Boolean = false) {
    Text(
        text,
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
        // A heading, so TalkBack users can move between the questions and hear which one a Yes or No answers.
        modifier = (if (first) Modifier else Modifier.padding(top = 12.dp)).heightIn(min = 24.dp).semantics { heading() },
    )
}

/** An optional Yes / No: tapping the selected answer again clears it. */
@Composable
private fun YesNo(value: Boolean?, onChange: (Boolean?) -> Unit) {
    OptionRow(stringResource(R.string.checkin_yes), value == true) { onChange(if (value == true) null else true) }
    OptionRow(stringResource(R.string.checkin_no), value == false) { onChange(if (value == false) null else false) }
}
