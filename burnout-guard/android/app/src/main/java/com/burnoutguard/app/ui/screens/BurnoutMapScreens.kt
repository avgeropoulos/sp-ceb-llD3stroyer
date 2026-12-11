package com.burnoutguard.app.ui.screens

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.widget.Toast
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.net.toUri
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.BreakAccess
import com.burnoutguard.core.CareSetting
import com.burnoutguard.core.MapFactor
import com.burnoutguard.core.MapFactorId
import com.burnoutguard.core.MapCheck
import com.burnoutguard.core.MapLevel
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapIntervention
import com.burnoutguard.core.NurseMapModel
import com.burnoutguard.core.NurseMapPlan
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseMapText
import com.burnoutguard.core.NurseProfile
import com.burnoutguard.core.NurseSex
import com.burnoutguard.core.PlanStep
import com.burnoutguard.core.ShiftLength
import java.time.ZonedDateTime
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/*
 * The burnout map (Shiftbloom only, docs/NURSE-MAP.md): the card on Today,
 * the questions, the map with its plan, and the two short plan pages. The engine and
 * every spec string are in :core (NurseMap.kt). The guided player and the research
 * charts are in GuidedSessionScreen.kt and ResearchCharts.kt.
 */

// ---------------------------------------------------------------------------------------------
// Level colours: soft green, soft yellow, soft orange, red-orange (never alarm red)
// ---------------------------------------------------------------------------------------------

/** True when the dark colours are in use. */
@Composable
internal fun isDarkTheme(): Boolean = Burnout.isDark

/** The solid colour of a level (the dot, the badge's edge). */
@Composable
fun levelColor(level: MapLevel): Color {
    val dark = isDarkTheme()
    return when (level) {
        MapLevel.STEADY -> if (dark) Color(0xFF7CC796) else Color(0xFF5BA472)
        MapLevel.WATCH -> if (dark) Color(0xFFE6C861) else Color(0xFFD4AC32)
        MapLevel.STRAINED -> if (dark) Color(0xFFF0A468) else Color(0xFFE08A45)
        MapLevel.HEAVY -> if (dark) Color(0xFFF08562) else Color(0xFFD9653B)
    }
}

/** The soft fill of a level's band on the map. */
@Composable
fun levelBandColor(level: MapLevel): Color = levelColor(level).copy(alpha = if (isDarkTheme()) 0.20f else 0.17f)

// ---------------------------------------------------------------------------------------------
// The questions
// ---------------------------------------------------------------------------------------------

private const val CBI_ITEMS = 7

/** The Quick check's items, as indices into the 7 (items 1, 2, 5 and 7). */
private val QUICK_ITEMS = NurseMap.QUICK_ITEMS

/**
 * The map's questions (docs/NURSE-MAP.md §5 and §12). They start with a choice between the
 * Quick check and the Full check, with [defaultCheck] selected (the snapshot: Quick; a retake:
 * the check used last time; a first map: Full), unless [startWith] opens one straight away
 * ("Take the Full check for the most accurate map" opens the Full check).
 *
 * Full check: "About your work" (prefilled from [initial]), then the seven questions one per
 * page, then the national survey's question (optional). About 3 minutes.
 * Quick check: sex, age, years in nursing, hours and setting, then items 1, 2, 5 and 7.
 *
 * When only Quick checks were taken so far ([onlyQuickAnswered]), only the five work questions
 * they ask are prefilled: direct care, shift, breaks and staffing were assumed, not answered.
 * A Quick check keeps [initial]'s other answers when a Full check gave them.
 */
@Composable
fun BurnoutMapQuestionsScreen(
    initial: NurseProfile?,
    onCancel: () -> Unit,
    defaultCheck: MapCheck = MapCheck.FULL,
    startWith: MapCheck? = null,
    onlyQuickAnswered: Boolean = false,
    onDone: (profile: NurseProfile, answers: List<Int?>, comparison: Int?, check: MapCheck) -> Unit,
) {
    // The check being answered; null while the choice is on screen.
    var check by rememberSaveable { mutableStateOf(startWith?.rawValue) }
    var chosen by rememberSaveable { mutableStateOf((startWith ?: defaultCheck).rawValue) }
    // Within the check: page 0 is the work page, then the items, then (Full) the comparison question.
    var page by rememberSaveable { mutableIntStateOf(0) }
    // The answers only a Full check gives, when one gave them.
    val assumed = initial?.takeUnless { onlyQuickAnswered }
    var sex by rememberSaveable { mutableStateOf(initial?.sex?.rawValue) }
    var age by rememberSaveable { mutableStateOf(initial?.age?.toString().orEmpty()) }
    var years by rememberSaveable { mutableStateOf(initial?.yearsInNursing?.toString().orEmpty()) }
    var hours by rememberSaveable { mutableStateOf(initial?.hoursPerWeek?.toString().orEmpty()) }
    var setting by rememberSaveable { mutableStateOf(initial?.setting?.rawValue) }
    var directCare by rememberSaveable { mutableStateOf(assumed?.directCare) }
    // "" = not answered yet, "unknown" = Not sure.
    var shift by rememberSaveable { mutableStateOf(assumed?.let { it.shiftLength?.rawValue ?: NurseMapRecord.UNKNOWN }.orEmpty()) }
    var breaks by rememberSaveable { mutableStateOf(assumed?.let { it.breaks?.rawValue ?: NurseMapRecord.UNKNOWN }.orEmpty()) }
    var patients by rememberSaveable { mutableStateOf(assumed?.patientsPerNurse?.toString().orEmpty()) }
    var patientsUnsure by rememberSaveable {
        mutableStateOf(assumed != null && assumed.setting.asksPatientsPerNurse && assumed.patientsPerNurse == null)
    }
    val answers = rememberSaveable(saver = androidx.compose.runtime.saveable.listSaver(
        save = { it.toList() },
        restore = { mutableStateListOf<Int>().apply { addAll(it) } },
    )) { mutableStateListOf(*Array(CBI_ITEMS) { -1 }) }
    var comparison by rememberSaveable { mutableStateOf<Int?>(null) }

    val current = check?.let { MapCheck.fromRawValue(it) }
    val quick = current == MapCheck.QUICK
    val chosenSetting = CareSetting.fromRawValue(setting)
    val asksPatients = chosenSetting?.asksPatientsPerNurse == true
    fun number(text: String, range: IntRange): Int? = text.trim().toIntOrNull()?.takeIf { it in range }
    val quickProfile: NurseProfile? = run {
        val s = NurseSex.fromRawValue(sex) ?: return@run null
        val a = number(age, NurseProfile.AGE_RANGE) ?: return@run null
        val y = number(years, NurseProfile.YEARS_RANGE) ?: return@run null
        val h = number(hours, NurseProfile.HOURS_RANGE) ?: return@run null
        val st = chosenSetting ?: return@run null
        NurseMap.quickProfile(s, a, h, st, y, previous = assumed)
    }
    val fullProfile: NurseProfile? = run {
        val q = quickProfile ?: return@run null
        val d = directCare ?: return@run null
        if (shift.isEmpty() || breaks.isEmpty()) return@run null
        val n = if (asksPatients) {
            if (patientsUnsure) null else number(patients, NurseProfile.PATIENTS_RANGE) ?: return@run null
        } else {
            null
        }
        NurseProfile(q.sex, q.age, q.yearsInNursing, q.hoursPerWeek, q.setting, d, ShiftLength.fromRawValue(shift), BreakAccess.fromRawValue(breaks), n)
    }
    val profile = if (quick) quickProfile else fullProfile
    val items = if (quick) QUICK_ITEMS.size else CBI_ITEMS
    // The work page, the items and (Full check) the comparison question.
    val pages = 1 + items + if (quick) 0 else 1
    // The 7-item index a question page asks.
    fun itemAt(page: Int): Int = if (quick) QUICK_ITEMS[page - 1] else page - 1
    val canAdvance = when (page) {
        0 -> profile != null
        in 1..items -> answers[itemAt(page)] >= 0
        else -> true
    }

    fun goBack() {
        when {
            current == null -> onCancel()
            page > 0 -> page -= 1
            startWith == null -> check = null
            else -> onCancel()
        }
    }
    BackHandler { goBack() }

    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(horizontal = 24.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        LinkButton(stringResource(if (current == null || (page == 0 && startWith != null)) R.string.cancel else R.string.back), ::goBack)
        if (current == null) {
            CheckChoice(MapCheck.fromRawValue(chosen), { chosen = it.rawValue }, Modifier.weight(1f))
            PrimaryButton(stringResource(R.string.next), onClick = {
                page = 0
                check = chosen
            })
            return@Column
        }
        val progressDescription = stringResource(R.string.checkin_progress, page + 1, pages)
        LinearProgressIndicator(
            progress = { (page + 1).toFloat() / pages },
            modifier = Modifier.fillMaxWidth().semantics { contentDescription = progressDescription },
            color = Burnout.colors.accent,
            trackColor = Burnout.colors.divider,
            drawStopIndicator = {},
        )
        // Each page starts at its top.
        key(check, page) {
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            when (page) {
                0 -> {
                    PageTitle(stringResource(R.string.map_q_work_title))
                    SecondaryText(stringResource(R.string.map_q_work_intro))
                    FieldTitle(stringResource(R.string.map_q_sex))
                    listOf(
                        NurseSex.FEMALE to R.string.map_q_sex_female,
                        NurseSex.MALE to R.string.map_q_sex_male,
                        NurseSex.OTHER to R.string.map_q_sex_other,
                    ).forEach { (value, label) -> OptionRow(stringResource(label), sex == value.rawValue) { sex = value.rawValue } }
                    NumberField(stringResource(R.string.map_q_age), stringResource(R.string.map_q_age_hint), age, NurseProfile.AGE_RANGE) { age = it }
                    NumberField(stringResource(R.string.map_q_years), stringResource(R.string.map_q_years_hint), years, NurseProfile.YEARS_RANGE) { years = it }
                    NumberField(stringResource(R.string.map_q_hours), stringResource(R.string.map_q_hours_hint), hours, NurseProfile.HOURS_RANGE) { hours = it }
                    FieldTitle(stringResource(R.string.map_q_setting))
                    CareSetting.entries.forEach { value ->
                        OptionRow(stringResource(settingLabel(value)), setting == value.rawValue) { setting = value.rawValue }
                    }
                    if (!quick) {
                        if (asksPatients) {
                            NumberField(stringResource(R.string.map_q_patients), stringResource(R.string.map_q_patients_hint), if (patientsUnsure) "" else patients, NurseProfile.PATIENTS_RANGE) {
                                patients = it
                                patientsUnsure = false
                            }
                            OptionRow(stringResource(R.string.map_q_patients_not_sure), patientsUnsure) { patientsUnsure = !patientsUnsure }
                        }
                        FieldTitle(stringResource(R.string.map_q_direct))
                        OptionRow(stringResource(R.string.map_q_yes), directCare == true) { directCare = true }
                        OptionRow(stringResource(R.string.map_q_no), directCare == false) { directCare = false }
                        FieldTitle(stringResource(R.string.map_q_shift))
                        (ShiftLength.entries.map { it.rawValue to shiftLabel(it) } + (NurseMapRecord.UNKNOWN to R.string.map_q_not_sure))
                            .forEach { (raw, label) -> OptionRow(stringResource(label), shift == raw) { shift = raw } }
                        FieldTitle(stringResource(R.string.map_q_breaks))
                        (BreakAccess.entries.map { it.rawValue to breaksLabel(it) } + (NurseMapRecord.UNKNOWN to R.string.map_q_not_sure))
                            .forEach { (raw, label) -> OptionRow(stringResource(label), breaks == raw) { breaks = raw } }
                    }
                }
                in 1..items -> {
                    val index = itemAt(page)
                    SecondaryText(stringResource(R.string.map_q_feeling_title) + " · " + stringResource(R.string.checkin_progress, page, items))
                    PageTitle(NurseMapText.cbiQuestions[index])
                    NurseMapText.cbiHelper(index)?.let { SecondaryText(it) }
                    NurseMapText.cbiAnswers(index).forEachIndexed { k, label ->
                        OptionRow(label, answers[index] == k) { answers[index] = k }
                    }
                }
                else -> {
                    PageTitle(NurseMapText.comparisonQuestion)
                    SecondaryText(stringResource(R.string.map_q_comparison_note))
                    NurseMapText.comparisonAnswers.forEachIndexed { k, label ->
                        OptionRow(label, comparison == k) { comparison = if (comparison == k) null else k }
                    }
                }
            }
        }
        }
        PrimaryButton(
            stringResource(if (page == pages - 1) R.string.map_q_show else R.string.next),
            enabled = canAdvance,
            onClick = {
                if (page < pages - 1) {
                    page += 1
                } else {
                    val p = profile ?: return@PrimaryButton
                    if (quick) {
                        if (QUICK_ITEMS.all { answers[it] >= 0 }) {
                            onDone(p, NurseMap.quickAnswers(QUICK_ITEMS.map { answers[it] }), null, MapCheck.QUICK)
                        }
                    } else if (answers.all { it >= 0 }) {
                        onDone(p, answers.toList(), comparison, MapCheck.FULL)
                    }
                }
            },
        )
    }
}

/** "Quick check" or "Full check", each with its one line (docs/NURSE-MAP.md §12). */
@Composable
private fun CheckChoice(selected: MapCheck, onSelect: (MapCheck) -> Unit, modifier: Modifier = Modifier) {
    Column(
        modifier.fillMaxWidth().verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        PageTitle(stringResource(R.string.map_check_title))
        Column(Modifier.selectableGroup(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            CheckOption(stringResource(R.string.map_check_quick), stringResource(R.string.map_check_quick_line), selected == MapCheck.QUICK) {
                onSelect(MapCheck.QUICK)
            }
            CheckOption(stringResource(R.string.map_check_full), stringResource(R.string.map_check_full_line), selected == MapCheck.FULL) {
                onSelect(MapCheck.FULL)
            }
        }
    }
}

/** One check to choose: a radio card with a bold title and a line under it. */
@Composable
private fun CheckOption(title: String, line: String, selected: Boolean, onClick: () -> Unit) {
    val colors = Burnout.colors
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp)
            .background(colors.card, RoundedCornerShape(14.dp))
            .border(1.5.dp, if (selected) colors.accent else Color.Transparent, RoundedCornerShape(14.dp))
            .selectable(selected = selected, role = Role.RadioButton, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            Text(line, style = MaterialTheme.typography.bodyMedium, color = colors.secondaryText)
        }
        Spacer(Modifier.width(12.dp))
        DecorativeIcon(
            if (selected) R.drawable.ic_check_circle else R.drawable.ic_circle,
            tint = if (selected) colors.accent else colors.secondaryText,
        )
    }
}

@Composable
internal fun PageTitle(text: String) {
    Text(text, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.SemiBold, modifier = Modifier.semantics { heading() })
}

@Composable
private fun FieldTitle(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.titleMedium,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier.padding(top = 8.dp).semantics { heading() },
    )
}

@Composable
private fun NumberField(label: String, hint: String, value: String, range: IntRange, onChange: (String) -> Unit) {
    val number = value.trim().toIntOrNull()
    val invalid = value.isNotBlank() && (number == null || number !in range)
    val colors = Burnout.colors
    OutlinedTextField(
        value = value,
        onValueChange = { text -> onChange(text.filter { it.isDigit() }.take(3)) },
        label = { Text(label) },
        supportingText = {
            Text(if (invalid) stringResource(R.string.map_q_number_error, range.first, range.last) else hint)
        },
        isError = invalid,
        singleLine = true,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
        shape = RoundedCornerShape(14.dp),
        colors = OutlinedTextFieldDefaults.colors(
            focusedBorderColor = colors.accent,
            focusedLabelColor = colors.accent,
            cursorColor = colors.accent,
            unfocusedContainerColor = colors.card,
            focusedContainerColor = colors.card,
            errorContainerColor = colors.card,
            unfocusedBorderColor = colors.divider,
        ),
        modifier = Modifier.fillMaxWidth(),
    )
}

internal fun settingLabel(setting: CareSetting): Int = when (setting) {
    CareSetting.HOSPITAL -> R.string.map_q_setting_hospital
    CareSetting.OTHER_INPATIENT -> R.string.map_q_setting_inpatient
    CareSetting.OUTPATIENT -> R.string.map_q_setting_outpatient
    CareSetting.NOT_PATIENT_FACING -> R.string.map_q_setting_none
}

private fun shiftLabel(length: ShiftLength): Int = when (length) {
    ShiftLength.UP_TO_8 -> R.string.map_q_shift_8
    ShiftLength.ABOUT_10 -> R.string.map_q_shift_10
    ShiftLength.TWELVE_PLUS -> R.string.map_q_shift_12
}

private fun breaksLabel(breaks: BreakAccess): Int = when (breaks) {
    BreakAccess.ALWAYS_USUALLY -> R.string.map_q_breaks_always
    BreakAccess.SOMETIMES -> R.string.map_q_breaks_sometimes
    BreakAccess.RARELY_NEVER -> R.string.map_q_breaks_rarely
}

// ---------------------------------------------------------------------------------------------
// The map
// ---------------------------------------------------------------------------------------------

/**
 * "Your burnout map": the plot, the level card (with 988 at level 4), "Where you could
 * be", the plan, "Why you're here" and "Compared with nurses nationally". Shows the latest result in [record].
 */
@Composable
fun BurnoutMapScreen(
    record: NurseMapRecord,
    onRetake: () -> Unit,
    onOpenStep: (PlanStep) -> Unit,
    onHowItWorks: () -> Unit,
    onBack: () -> Unit,
    /** "Protect your next break": when the reminder will fire, or null if it couldn't be set. */
    onScheduleBreak: () -> ZonedDateTime? = { null },
    /** "Where you could be": the "Your plan" choices changed (saved with the map). */
    onPlanChange: (NurseMapPlan) -> Unit = {},
    /** "What helps you most" (docs/NURSE-MAP.md §10), right under the level card. */
    onWhatHelps: () -> Unit = {},
    /** "Take the Full check for the most accurate map", after a Quick check (docs/NURSE-MAP.md §12). */
    onTakeFullCheck: () -> Unit = {},
    model: NurseMapModel = NurseMapModel.bundled,
) {
    val latest = record.latest
    // The saved plan, or the latest change while its save is on the way (so an older
    // save arriving late never undoes a newer tap).
    var edited by remember { mutableStateOf<NurseMapPlan?>(null) }
    LaunchedEffect(record.plan) { if (record.plan == edited) edited = null }
    val plan = edited ?: record.planOrDefault
    val profile = record.profile
    AppScreen(title = stringResource(R.string.map_title), onBack = onBack) {
        if (latest == null || profile == null) {
            SecondaryText(stringResource(R.string.map_card_body))
            PrimaryButton(stringResource(R.string.map_card_start), onRetake)
            return@AppScreen
        }
        val factors = remember(profile) { NurseMap.likelihood(profile, model).factors }

        // Where you are, then the plot: side by side when the screen is wide (landscape).
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            if (maxWidth >= WIDE_MAP_LAYOUT) {
                Row(horizontalArrangement = Arrangement.spacedBy(16.dp), verticalAlignment = Alignment.Top) {
                    WhereYouAreCard(latest, Modifier.weight(1f), onTakeFullCheck, profile)
                    MapPlotCard(record, latest, model, Modifier.weight(1f))
                }
            } else {
                Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    WhereYouAreCard(latest, onTakeFullCheck = onTakeFullCheck, profile = profile)
                    MapPlotCard(record, latest, model)
                }
            }
        }

        LevelCard(latest, previous = record.previousResult, showScore = true)
        WhatHelpsButton(onWhatHelps)
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            ValueTile(stringResource(R.string.map_score_label), stringResource(R.string.map_score_value, NurseMap.rounded(latest.cbiScore)), Modifier.weight(1f).fillMaxHeight())
            ValueTile(stringResource(R.string.map_likelihood_label), stringResource(R.string.map_likelihood_value, NurseMap.rounded(latest.likelihood * 100)), Modifier.weight(1f).fillMaxHeight())
        }
        SecondaryText(
            stringResource(R.string.map_percentile_line, NurseMap.rounded(latest.percentile)) + " " +
                stringResource(R.string.map_from_answers, latest.date.shortDate()),
        )
        if (latest.level == MapLevel.HEAVY) CrisisCard()
        WhereYouCouldBeCard(profile, latest.cbiScore, plan, onPlanChange = { edited = it; onPlanChange(it) }, model = model)

        PlanCard(NurseMap.plan(latest.level), onOpenStep, onScheduleBreak)
        WhyCard(factors.filter { it.isShown }.take(5), profile)
        CompareCard(latest.comparison, model)

        PrimaryButton(stringResource(R.string.map_retake), onRetake)
        LinkButton(stringResource(R.string.map_how), onHowItWorks, Modifier.align(Alignment.CenterHorizontally))
        SecondaryText(stringResource(R.string.map_private), small = true)
        WellnessDisclaimer()
    }
}

/** From this width up, the full map puts "Where you are" beside the plot. */
private val WIDE_MAP_LAYOUT = 640.dp

/** The plot never grows past this, so it stays square and readable (docs/NURSE-NAV.md §6). */
private val MAX_MAP_SIDE = 420.dp

/** Room kept on a short (landscape) screen for the words above and below the plot. */
private val MAP_HEIGHT_ALLOWANCE = 160.dp

/**
 * The plot, square and centred: min(available width, 420), and never taller than a short
 * screen can show with its titles, so the dot stays on screen in landscape.
 */
@Composable
private fun MapPlotCard(record: NurseMapRecord, latest: NurseMapResult, model: NurseMapModel, modifier: Modifier = Modifier) {
    val screenHeight = androidx.compose.ui.platform.LocalConfiguration.current.screenHeightDp.dp
    BgCard(modifier, spacing = 12) {
        BoxWithConstraints(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            val side = minOf(maxWidth, MAX_MAP_SIDE, (screenHeight - MAP_HEIGHT_ALLOWANCE).coerceAtLeast(200.dp))
            MapPlot(latest, record.trail, Modifier.width(side), quadrants = true)
        }
        SecondaryText(stringResource(R.string.map_plot_key), small = true)
        ChartMeaning(stringResource(R.string.map_meaning, latest.level.number, latest.level.title, NurseMap.rounded(latest.percentile)))
        Text(stringResource(R.string.map_key), style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
        SeeTheNumbers {
            SecondaryText(stringResource(R.string.map_legend), small = true)
            SecondaryText(
                stringResource(R.string.map_numbers_across, NurseMap.rounded(latest.percentile).coerceIn(0, 100)) + " " +
                    stringResource(R.string.map_score_label) + ": " + stringResource(R.string.map_score_value, NurseMap.rounded(latest.cbiScore)) + ". " +
                    stringResource(R.string.map_likelihood_label) + ": " + stringResource(R.string.map_likelihood_value, NurseMap.rounded(latest.likelihood * 100)) + ".",
                small = true,
            )
        }
    }
}

/** "What helps you most": the prominent way from the map to the ranked list. */
@Composable
private fun WhatHelpsButton(onClick: () -> Unit) {
    PrimaryButton(stringResource(R.string.helps_title), onClick) {
        DecorativeIcon(R.drawable.ic_sparkle, Modifier.size(22.dp), tint = Burnout.colors.onAccent)
        Spacer(Modifier.width(10.dp))
        Text(stringResource(R.string.helps_title), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f, fill = false))
        Spacer(Modifier.width(6.dp))
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(22.dp), tint = Burnout.colors.onAccent)
    }
}

@Composable
private fun ValueTile(label: String, value: String, modifier: Modifier = Modifier) {
    Column(
        modifier
            .background(Burnout.colors.card, RoundedCornerShape(14.dp))
            .padding(vertical = 12.dp, horizontal = 12.dp)
            .semantics(mergeDescendants = true) {},
    ) {
        SecondaryText(label, small = true)
        Text(value, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
internal fun LevelCard(
    result: NurseMapResult,
    /** SB-02: the result before [result], for the history line under the score. */
    previous: NurseMapResult? = null,
    /** SB-02: show "Your score: 54 (Full check, Nov 28)." in the card (the snapshot). */
    showScore: Boolean = false,
) {
    val color = levelColor(result.level)
    Row(
        Modifier
            .fillMaxWidth()
            .height(IntrinsicSize.Min)
            .clip(RoundedCornerShape(18.dp))
            .background(Burnout.colors.card),
    ) {
        Box(Modifier.width(6.dp).fillMaxHeight().background(color).clearAndSetSemantics {})
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    Modifier
                        .background(levelBandColor(result.level), RoundedCornerShape(50))
                        .padding(horizontal = 12.dp, vertical = 4.dp),
                ) {
                    Text(
                        stringResource(R.string.map_level, result.level.number, result.level.title),
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.semantics { heading() },
                    )
                }
            }
            // SB-02b: why the level is above the score's own band, under the chip.
            levelNoteText(result)?.let { Text(it, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold) }
            if (showScore) ScoreStoryLines(result, previous)
            Text(result.level.wording, style = MaterialTheme.typography.bodyLarge)
            SecondaryText(NurseMapText.scoreBandSentence(result.cbiScore), small = true)
        }
    }
}

/**
 * SB-04: the burnout map results without a plan, read-only: each result (newest first) as its
 * level card with the score, its check and date, and the history line. The map's tools (the
 * plan, Where you could be, a new check) are part of a plan: one "See plans" line.
 */
@Composable
fun MapResultsReadOnlyScreen(record: NurseMapRecord, onSeePlans: () -> Unit, onBack: () -> Unit) {
    AppScreen(title = stringResource(R.string.trends_map_row), onBack = onBack) {
        val results = record.results
        if (results.isEmpty()) SecondaryText(stringResource(R.string.map_card_title))
        for (i in results.indices.reversed()) {
            LevelCard(results[i], previous = results.getOrNull(i - 1), showScore = true)
        }
        BgCard(spacing = 8) {
            SecondaryText(stringResource(R.string.read_only_line_nurse))
            PrimaryButton(stringResource(R.string.see_plans_nurse), onSeePlans)
        }
    }
}

/** Level 4: the 988 line and a call button, above the plan. */
@Composable
internal fun CrisisCard() {
    val context = LocalContext.current
    BgCard(spacing = 12) {
        Text(NurseMapText.crisis, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
        PrimaryButton(stringResource(R.string.map_call_988), { dial988(context) })
    }
}

fun dial988(context: Context) {
    try {
        context.startActivity(Intent(Intent.ACTION_DIAL, "tel:988".toUri()).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
        Toast.makeText(context, R.string.settings_no_app, Toast.LENGTH_LONG).show()
    }
}

@Composable
internal fun PlanCard(plan: List<PlanStep>, onOpenStep: (PlanStep) -> Unit, onScheduleBreak: () -> ZonedDateTime?) {
    val context = LocalContext.current
    // The break reminder's time as shown ("3:45 PM"), or BREAK_NOT_SET.
    var breakStatus by rememberSaveable { mutableStateOf<String?>(null) }
    val requestBreak = rememberNotificationPermissionRequest { allowed ->
        val time = if (allowed) onScheduleBreak() else null
        breakStatus = time?.let { reminderTimeText(context, it) } ?: BREAK_NOT_SET
    }
    SectionTitle(stringResource(R.string.map_plan_title))
    SecondaryText(stringResource(R.string.map_plan_intro))
    BgCard(spacing = 0) {
        plan.forEachIndexed { index, step ->
            if (index > 0) CardDivider()
            Row(
                Modifier
                    .fillMaxWidth()
                    .heightIn(min = 56.dp)
                    .clickable(role = Role.Button) { if (step == PlanStep.PROTECT_BREAKS) requestBreak() else onOpenStep(step) }
                    .padding(vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(
                    Modifier
                        .defaultMinSize(28.dp, 28.dp)
                        .background(Burnout.colors.accent.copy(alpha = 0.14f), CircleShape)
                        .padding(horizontal = 6.dp)
                        .clearAndSetSemantics {},
                    contentAlignment = Alignment.Center,
                ) {
                    Text("${index + 1}", style = MaterialTheme.typography.labelLarge, color = Burnout.colors.accent, fontWeight = FontWeight.SemiBold)
                }
                Spacer(Modifier.width(14.dp))
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(step.title, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                    SecondaryText(step.line, small = true)
                    if (step == PlanStep.PROTECT_BREAKS) {
                        breakStatus?.let { status ->
                            Text(
                                if (status == BREAK_NOT_SET) stringResource(R.string.nudge_break_failed) else stringResource(R.string.nudge_break_set, status),
                                color = Burnout.colors.accent,
                                style = MaterialTheme.typography.bodyMedium,
                            )
                        }
                    }
                }
                Spacer(Modifier.width(8.dp))
                DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
            }
        }
    }
}

private const val BREAK_NOT_SET = "failed"

@Composable
private fun WhyCard(shown: List<MapFactor>, profile: NurseProfile) {
    BgCard(spacing = 10) {
        SectionTitle(stringResource(R.string.map_why_title))
        SecondaryText(stringResource(R.string.map_why_intro), small = true)
        if (shown.isEmpty()) {
            Text(stringResource(R.string.map_why_typical), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            SecondaryText(stringResource(R.string.map_why_typical_body))
        } else {
            shown.forEach { factor ->
                CardDivider()
                Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.CenterVertically) {
                    DirectionMark(factor.multiplier > 1, Modifier.size(18.dp))
                    Spacer(Modifier.width(10.dp))
                    Column(Modifier.weight(1f)) {
                        Text(factorLabel(factor, profile), style = MaterialTheme.typography.bodyMedium)
                        Text(
                            NurseMapText.multiplier(factor.multiplier),
                            style = MaterialTheme.typography.bodyMedium,
                            fontWeight = FontWeight.SemiBold,
                            color = if (factor.multiplier > 1) Burnout.colors.warm else Burnout.colors.accent,
                        )
                    }
                }
            }
        }
    }
}

/** A small up or down arrow beside a factor. Decorative: the words say the same. */
@Composable
private fun DirectionMark(up: Boolean, modifier: Modifier) {
    val color = if (up) Burnout.colors.warm else Burnout.colors.accent
    Canvas(modifier.clearAndSetSemantics {}) {
        val w = size.width
        val h = size.height
        val path = Path().apply {
            if (up) {
                moveTo(w / 2, h * 0.15f); lineTo(w * 0.9f, h * 0.8f); lineTo(w * 0.1f, h * 0.8f)
            } else {
                moveTo(w / 2, h * 0.85f); lineTo(w * 0.9f, h * 0.2f); lineTo(w * 0.1f, h * 0.2f)
            }
            close()
        }
        drawPath(path, color)
    }
}

@Composable
private fun factorLabel(factor: MapFactor, p: NurseProfile): String = when (factor.id) {
    MapFactorId.HOURS -> stringResource(R.string.map_factor_hours, p.hoursPerWeek)
    MapFactorId.AGE -> stringResource(R.string.map_factor_age, p.age)
    MapFactorId.YEARS -> stringResource(R.string.map_factor_years, p.yearsInNursing)
    MapFactorId.SETTING -> stringResource(R.string.map_factor_setting, stringResource(settingLabel(p.setting)))
    MapFactorId.DIRECT_CARE -> stringResource(R.string.map_factor_direct_care)
    MapFactorId.SEX -> stringResource(
        when (p.sex) {
            NurseSex.FEMALE -> R.string.map_factor_sex_female
            NurseSex.MALE -> R.string.map_factor_sex_male
            NurseSex.OTHER -> R.string.map_factor_sex_other
        },
    )
    MapFactorId.STAFFING -> stringResource(R.string.map_factor_staffing, p.patientsPerNurse ?: 0)
    MapFactorId.SHIFT -> stringResource(R.string.map_factor_shift, p.shiftLength?.let { stringResource(shiftLabel(it)) }.orEmpty())
    MapFactorId.BREAKS -> stringResource(R.string.map_factor_breaks, p.breaks?.let { stringResource(breaksLabel(it)) }.orEmpty())
}

@Composable
private fun CompareCard(comparison: Int?, model: NurseMapModel) {
    val year = model.latestYear
    BgCard(spacing = 10) {
        SectionTitle(stringResource(R.string.map_compare_title))
        ChartMeaning(
            if (comparison == null) {
                stringResource(R.string.map_compare_meaning_skipped, NurseMap.rounded(year.high * 100))
            } else {
                stringResource(R.string.map_compare_meaning, NurseMap.rounded(year.distribution[comparison].second * 100))
            },
        )
        if (comparison == null) {
            SecondaryText(stringResource(R.string.map_compare_skipped))
        } else {
            val share = year.distribution[comparison].second
            Text(
                stringResource(R.string.map_compare_you, NurseMapText.comparisonAnswers[comparison]) + " " +
                    stringResource(R.string.map_compare_share, NurseMap.rounded(share * 100)),
                style = MaterialTheme.typography.bodyLarge,
            )
        }
        SecondaryText(stringResource(R.string.map_compare_question, NurseMapText.comparisonQuestion), small = true)
        val max = year.distribution.maxOf { it.second }
        year.distribution.forEachIndexed { index, (label, share) ->
            val pct = NurseMap.rounded(share * 100)
            val yours = index == comparison
            HBarRow(
                label = if (yours) "$label (${stringResource(R.string.map_compare_yours)})" else label,
                fraction = (share / max).toFloat(),
                valueText = "$pct%",
                highlight = yours,
                description = stringResource(if (yours) R.string.map_compare_bar_yours_cd else R.string.map_compare_bar_cd, label, pct),
                muted = comparison != null && !yours,
            )
        }
        SecondaryText(stringResource(R.string.chart_source, model.surveyName), small = true)
    }
}

/**
 * The square map: level bands up the side, the US median (dashed, at 50) and the highest
 * quarter (shaded, 75 to 100) across, the user's dot and a faded trail of earlier results.
 * Across is the percentile among US nurses (0 to 100), the same number as the work-load
 * meter, so the dot and the meter agree (docs/NURSE-NAV.md §6). Screen readers get one
 * summary sentence instead of the drawing.
 */
@Composable
fun MapPlot(
    latest: NurseMapResult,
    trail: List<NurseMapResult>,
    modifier: Modifier = Modifier,
    /** The four corner labels ("Lighter load, feeling OK" ...), on the full map (docs/NURSE-NAV.md §6). */
    quadrants: Boolean = false,
) {
    val colors = Burnout.colors
    val summary = NurseMapText.summary(latest.cbiScore, latest.likelihood, latest.percentile, latest.level)
    val measurer = rememberTextMeasurer()
    val bandColors = MapLevel.entries.map { levelBandColor(it) }
    val dotColors = MapLevel.entries.associateWith { levelColor(it) }
    val axisX = stringResource(R.string.map_axis_x)
    val axisXSub = stringResource(R.string.map_axis_x_sub)
    val axisY = stringResource(R.string.map_axis_y)
    val medianLabel = stringResource(R.string.map_median)
    val topLabel = stringResource(R.string.map_top_quarter)
    val youLabel = stringResource(R.string.map_you)
    val youStyle = TextStyle(fontSize = 14.sp, color = colors.text, fontWeight = FontWeight.Bold)
    val median = NurseMap.MAP_MEDIAN_PERCENTILE
    val q75 = NurseMap.MAP_TOP_QUARTER_PERCENTILE
    val small = TextStyle(fontSize = 11.sp, color = colors.secondaryText)
    val bandStyle = TextStyle(fontSize = 11.sp, color = colors.text.copy(alpha = 0.7f), fontWeight = FontWeight.SemiBold)
    val quadrantStyle = TextStyle(fontSize = 10.sp, lineHeight = 12.sp, color = colors.secondaryText, fontWeight = FontWeight.SemiBold)
    val quadrantTexts = if (quadrants) {
        listOf(
            stringResource(R.string.map_quadrant_light_feeling),
            stringResource(R.string.map_quadrant_heavy_feeling),
            stringResource(R.string.map_quadrant_light_ok),
            stringResource(R.string.map_quadrant_heavy_ok),
        )
    } else {
        emptyList()
    }

    Column(modifier.clearAndSetSemantics { contentDescription = summary }) {
        Text(axisY, style = MaterialTheme.typography.labelLarge, color = colors.secondaryText)
        Canvas(Modifier.fillMaxWidth().aspectRatio(1f).padding(top = 4.dp)) {
            val tickLayouts = listOf(0, 35, 50, 75, 100).map { it to measurer.measure("$it", small) }
            val left = tickLayouts.maxOf { it.second.size.width } + 6.dp.toPx()
            val xTicks = listOf(0, 25, 50, 75, 100).map { it to measurer.measure("$it", small) }
            val bottomPad = xTicks.maxOf { it.second.size.height } + 6.dp.toPx()
            val right = xTicks.last().second.size.width / 2f + 2.dp.toPx()
            val top = 2.dp.toPx()
            val w = size.width - left - right
            val h = size.height - top - bottomPad
            fun px(pct: Double) = left + (pct.coerceIn(0.0, 100.0) / 100 * w).toFloat()
            fun py(score: Double) = top + ((1 - score.coerceIn(0.0, 100.0) / 100) * h).toFloat()

            // Level bands.
            NurseMap.LEVEL_BANDS.forEachIndexed { i, (lo, hi) ->
                drawRect(bandColors[i], Offset(left, py(hi)), Size(w, py(lo) - py(hi)))
            }
            // The highest quarter of US nurses: a shaded, hatched strip.
            val stripLeft = px(q75)
            drawRect(colors.text.copy(alpha = 0.05f), Offset(stripLeft, top), Size(left + w - stripLeft, h))
            clipRect(stripLeft, top, left + w, top + h) {
                val step = 10.dp.toPx()
                var x = stripLeft - h
                while (x < left + w) {
                    drawLine(colors.text.copy(alpha = 0.08f), Offset(x, top + h), Offset(x + h, top), 1.dp.toPx())
                    x += step
                }
            }
            drawLine(colors.text.copy(alpha = 0.25f), Offset(stripLeft, top), Offset(stripLeft, top + h), 1.dp.toPx())
            // Band edges and the frame.
            listOf(35.0, 50.0, 75.0).forEach { s ->
                drawLine(colors.card.copy(alpha = 0.9f), Offset(left, py(s)), Offset(left + w, py(s)), 1.5.dp.toPx())
            }
            drawRect(colors.divider, Offset(left, top), Size(w, h), style = Stroke(1.dp.toPx()))
            // The US median.
            val mx = px(median)
            drawLine(
                colors.text.copy(alpha = 0.55f), Offset(mx, top), Offset(mx, top + h), 1.5.dp.toPx(),
                pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 5.dp.toPx())),
            )
            // Where the plot's own words are, so later words and "You" can keep clear of them.
            val labels = mutableListOf<Rect>()
            fun free(r: Rect) = labels.none { it.overlaps(r) }
            // The four corners, first: what each part of the map means.
            if (quadrantTexts.isNotEmpty()) {
                val inset = 4.dp.toPx()
                val padX = 4.dp.toPx()
                val padY = 2.dp.toPx()
                val maxWidth = (w / 2f - 2 * inset - 2 * padX).toInt().coerceAtLeast(1)
                quadrantTexts.forEachIndexed { i, text ->
                    val oneLine = measurer.measure(text, quadrantStyle)
                    // Too wide for one line: break after the comma, not mid-phrase.
                    val shown = if (oneLine.size.width <= maxWidth) text else text.replaceFirst(", ", ",\n")
                    val layout = measurer.measure(shown, quadrantStyle, constraints = androidx.compose.ui.unit.Constraints(maxWidth = maxWidth))
                    val boxW = layout.size.width + 2 * padX
                    val boxH = layout.size.height + 2 * padY
                    val x = if (i % 2 == 0) left + inset else left + w - inset - boxW
                    val y = if (i < 2) top + inset else top + h - inset - boxH
                    drawRoundRect(colors.card.copy(alpha = 0.82f), Offset(x, y), Size(boxW, boxH), CornerRadius(5.dp.toPx()))
                    drawText(layout, topLeft = Offset(x + padX, y + padY))
                    labels += Rect(Offset(x, y), Size(boxW, boxH))
                }
            }
            val medianText = measurer.measure(medianLabel, small)
            val inPlotLabels = quadrantTexts.isEmpty()
            val medianTop = Offset((mx - medianText.size.width - 4.dp.toPx()).coerceAtLeast(left + 2.dp.toPx()), top + 4.dp.toPx())
            // Beside the line at the top, or else halfway up, on whichever side has room.
            val medianAt = listOf(
                medianTop,
                Offset(medianTop.x, top + h / 2f - medianText.size.height / 2f),
                Offset(mx + 4.dp.toPx(), top + h / 2f - medianText.size.height / 2f),
            ).firstOrNull { free(Rect(it, Size(medianText.size.width.toFloat(), medianText.size.height.toFloat()))) }
            if (medianAt != null && inPlotLabels) {
                drawText(medianText, topLeft = medianAt)
                labels += Rect(medianAt, Size(medianText.size.width.toFloat(), medianText.size.height.toFloat()))
            }
            val topText = measurer.measure(topLabel, small)
            if (inPlotLabels && stripLeft + 4.dp.toPx() + topText.size.width <= left + w) {
                val topSize = Size(topText.size.width.toFloat(), topText.size.height.toFloat())
                val topAt = listOf(
                    Offset(stripLeft + 4.dp.toPx(), top + 4.dp.toPx()),
                    Offset(stripLeft + 4.dp.toPx(), top + h / 2f - topText.size.height / 2f),
                ).firstOrNull { free(Rect(it, topSize)) }
                if (topAt != null) {
                    drawText(topText, topLeft = topAt)
                    labels += Rect(topAt, topSize)
                }
            }
            // Band names, at the bottom left of each band (or its top left, when a corner label is there).
            MapLevel.entries.forEachIndexed { i, level ->
                val (lo, hi) = NurseMap.LEVEL_BANDS[i]
                val layout = measurer.measure(level.title, bandStyle)
                val size = Size(layout.size.width.toFloat(), layout.size.height.toFloat())
                if (py(lo) - py(hi) > layout.size.height + 4.dp.toPx()) {
                    val at = listOf(
                        Offset(left + 6.dp.toPx(), py(lo) - layout.size.height - 3.dp.toPx()),
                        Offset(left + 6.dp.toPx(), py(hi) + 3.dp.toPx()),
                    ).firstOrNull { free(Rect(it, size)) }
                    if (at != null) {
                        drawText(layout, topLeft = at)
                        labels += Rect(at, size)
                    }
                }
            }
            // Ticks.
            tickLayouts.forEach { (s, layout) ->
                drawText(layout, topLeft = Offset(left - layout.size.width - 4.dp.toPx(), py(s.toDouble()) - layout.size.height / 2f))
            }
            xTicks.forEach { (p, layout) ->
                drawText(layout, topLeft = Offset(px(p.toDouble()) - layout.size.width / 2f, top + h + 4.dp.toPx()))
            }

            // The trail: earlier results, oldest first, with arrows towards the newer one.
            val points = trail.map { Offset(px(it.percentile), py(it.cbiScore)) to it.level } + (Offset(px(latest.percentile), py(latest.cbiScore)) to latest.level)
            val trailR = 5.dp.toPx()
            val dotR = 9.dp.toPx()
            for (i in 0 until points.size - 1) {
                val from = points[i].first
                val to = points[i + 1].first
                val endGap = if (i + 1 == points.size - 1) dotR + 3.dp.toPx() else trailR + 2.dp.toPx()
                drawArrow(from, to, trailR + 2.dp.toPx(), endGap, colors.text.copy(alpha = 0.35f))
            }
            points.dropLast(1).forEach { (at, level) ->
                drawCircle(dotColors.getValue(level).copy(alpha = 0.45f), trailR, at)
                drawCircle(colors.card.copy(alpha = 0.8f), trailR, at, style = Stroke(1.dp.toPx()))
            }
            val (at, level) = points.last()
            drawCircle(dotColors.getValue(level).copy(alpha = 0.25f), dotR * 1.9f, at)
            drawCircle(dotColors.getValue(level), dotR, at)
            drawCircle(colors.card, dotR, at, style = Stroke(2.5.dp.toPx()))
            // "You" beside the dot: right, left, above or below, the first that stays inside
            // the plot and off its other words.
            val you = measurer.measure(youLabel, youStyle)
            val gap = dotR * 1.9f + 3.dp.toPx()
            val padX = 5.dp.toPx()
            val boxW = you.size.width + 2 * padX
            val boxH = you.size.height.toFloat()
            val midY = at.y - boxH / 2f
            val candidates = listOf(
                Offset(at.x + gap, midY), Offset(at.x - gap - boxW, midY),
                Offset(at.x - boxW / 2f, at.y - gap - boxH), Offset(at.x - boxW / 2f, at.y + gap),
            )
            val plot = Rect(left, top, left + w, top + h)
            fun fits(o: Offset): Boolean {
                val r = Rect(o, Size(boxW, boxH))
                return r.left >= plot.left && r.right <= plot.right && r.top >= plot.top && r.bottom <= plot.bottom && labels.none { it.overlaps(r) }
            }
            val box = candidates.firstOrNull(::fits)
                ?: candidates[0].let { Offset(it.x.coerceIn(left, left + w - boxW), it.y.coerceIn(top, top + h - boxH)) }
            drawRoundRect(colors.card.copy(alpha = 0.9f), box, Size(boxW, boxH), CornerRadius(6.dp.toPx()))
            drawText(you, topLeft = Offset(box.x + padX, box.y))
        }
        // On the full map the title may run wider than a small (landscape) plot, on one line.
        val oneLine = quadrants && androidx.compose.ui.platform.LocalDensity.current.fontScale < 1.3f
        Text(
            axisX,
            style = MaterialTheme.typography.labelLarge,
            color = colors.secondaryText,
            textAlign = TextAlign.Center,
            maxLines = if (oneLine) 1 else Int.MAX_VALUE,
            modifier = Modifier.fillMaxWidth().then(if (oneLine) Modifier.wrapContentWidth(unbounded = true) else Modifier).padding(top = 2.dp),
        )
        Text(
            axisXSub,
            style = MaterialTheme.typography.labelSmall,
            color = colors.secondaryText,
            textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth(),
        )
    }
}

/** A line from [from] to [to] with a small arrowhead, stopping short of both dots. */
internal fun DrawScope.drawArrow(from: Offset, to: Offset, startGap: Float, endGap: Float, color: Color) {
    val dx = to.x - from.x
    val dy = to.y - from.y
    val length = kotlin.math.sqrt(dx * dx + dy * dy)
    if (length < startGap + endGap + 4f) return
    val ux = dx / length
    val uy = dy / length
    val start = Offset(from.x + ux * startGap, from.y + uy * startGap)
    val end = Offset(to.x - ux * endGap, to.y - uy * endGap)
    val stroke = 1.5.dp.toPx()
    drawLine(color, start, end, stroke, StrokeCap.Round)
    val angle = atan2(uy, ux)
    val head = 6.dp.toPx()
    for (side in listOf(-1, 1)) {
        val a = angle + side * 0.5f
        drawLine(color, end, Offset(end.x - head * cos(a), end.y - head * sin(a)), stroke, StrokeCap.Round)
    }
}

// ---------------------------------------------------------------------------------------------
// The two short plan pages
// ---------------------------------------------------------------------------------------------

/** "Plan some recovery": three short cards, no medical claims. */
@Composable
fun PlanRecoveryScreen(onBack: () -> Unit, model: NurseMapModel = NurseMapModel.bundled) {
    AppScreen(title = PlanStep.PLAN_RECOVERY.title, onBack = onBack) {
        NurseIllustration(Illustration.BREAK, maxHeight = 140.dp)
        InfoCard(NurseMapText.recoveryTimeOffTitle, NurseMapText.recoveryTimeOff)
        InfoCard(NurseMapText.recoveryScheduleTitle, NurseMapText.recoverySchedule) {
            model.intervention("schedule-choice")?.let { EvidenceBlock(it) }
        }
        InfoCard(NurseMapText.recoveryStaffingTitle, NurseMapText.recoveryStaffing) {
            StaffingEvidence(model)
        }
        WellnessDisclaimer()
    }
}

/** "Talk with someone you trust": the EAP, other people to talk with, 988, and the evidence. */
@Composable
fun TalkToSomeoneScreen(onBack: () -> Unit, model: NurseMapModel = NurseMapModel.bundled) {
    val context = LocalContext.current
    AppScreen(title = PlanStep.TALK_TO_SOMEONE.title, onBack = onBack) {
        NurseIllustration(Illustration.TEAM, maxHeight = 140.dp)
        BgCard(spacing = 10) {
            Text(NurseMapText.talkEap, style = MaterialTheme.typography.bodyLarge)
        }
        BgCard(spacing = 10) {
            SectionTitle(stringResource(R.string.map_talk_also))
            NurseMapText.talkOptions.forEach { option ->
                Row(verticalAlignment = Alignment.Top) {
                    val accent = Burnout.colors.accent
                    Canvas(Modifier.padding(top = 8.dp, end = 10.dp).size(6.dp)) { drawCircle(accent) }
                    Text(option, style = MaterialTheme.typography.bodyLarge)
                }
            }
        }
        BgCard(spacing = 12) {
            Text(NurseMapText.crisis, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            PrimaryButton(stringResource(R.string.map_call_988), { dial988(context) })
        }
        model.intervention("interventions-nurses-2024")?.let { intervention ->
            BgCard(spacing = 10) {
                SectionTitle(stringResource(R.string.map_what_research))
                EvidenceBlock(intervention)
            }
        }
        WellnessDisclaimer()
    }
}

@Composable
private fun InfoCard(title: String, body: String, extra: @Composable ColumnScope.() -> Unit = {}) {
    BgCard(spacing = 10) {
        SectionTitle(title)
        Text(body, style = MaterialTheme.typography.bodyLarge)
        extra()
    }
}

/** A published finding: its wording, figure, design and a link to it. */
@Composable
fun EvidenceBlock(item: NurseMapIntervention) {
    EvidenceLines(item.wording, item.figure, item.design, item.citation, item.url)
}

@Composable
private fun StaffingEvidence(model: NurseMapModel) {
    val f = model.meta("staffing")
    EvidenceLines(
        wording = stringResource(R.string.chart_4_takeaway, NurseMap.multiplierText(f.or), NurseMap.multiplierText(kotlin.math.exp(f.logOR * 4))),
        figure = stringResource(R.string.chart_4_source, f.k, ratio(f.or), ratio(f.lo), ratio(f.hi)),
        design = null,
        citation = f.studies.joinToString("; ") { it.label },
        url = f.studies.first().url,
    )
}

@Composable
internal fun EvidenceLines(wording: String, figure: String, design: String?, citation: String, url: String) {
    val context = LocalContext.current
    Column(
        Modifier
            .fillMaxWidth()
            .background(Burnout.colors.background, RoundedCornerShape(12.dp))
            .padding(12.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text(wording, style = MaterialTheme.typography.bodyMedium)
        Text(figure, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
        design?.let { SecondaryText(it, small = true) }
        SecondaryText(citation, small = true)
        val description = stringResource(R.string.map_evidence_open_cd, citation.substringBefore('.'))
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 48.dp)
                .clickable(role = Role.Button) { openUrl(context, url) }
                .semantics(mergeDescendants = true) { contentDescription = description },
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(stringResource(R.string.map_evidence_open), color = Burnout.colors.accent, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
            DecorativeIcon(R.drawable.ic_open_in_new, Modifier.size(18.dp))
        }
    }
}

/** "1.22": an odds ratio to two decimal places. */
internal fun ratio(value: Double): String = String.format(java.util.Locale.US, "%.2f", com.burnoutguard.app.ui.roundHalfAway(value * 100) / 100)

/** Unwind from the plan: the same three games as the Today card. */
@Composable
fun UnwindPickerScreen(onOpen: (UnwindGame) -> Unit, onBack: () -> Unit) {
    AppScreen(title = null, onBack = onBack) {
        UnwindCard(onOpen)
    }
}
