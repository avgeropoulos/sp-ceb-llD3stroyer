package com.burnoutguard.app.ui.screens

import android.app.DatePickerDialog
import android.app.TimePickerDialog
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.INVALID_AMOUNT
import com.burnoutguard.app.amountText
import com.burnoutguard.app.formatMoney
import com.burnoutguard.app.parseAmount
import com.burnoutguard.app.timeOfShiftMinute
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.OptionRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.weekdayLong
import com.burnoutguard.core.CeEntry
import com.burnoutguard.core.Credential
import com.burnoutguard.core.CredentialState
import com.burnoutguard.core.CredentialStatus
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseFindings
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.NurseTools
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.PayShift
import com.burnoutguard.core.PaySettings
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSchedule
import com.burnoutguard.core.ShiftSleepKind
import com.burnoutguard.core.ShiftSleepPlanner
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.format.TextStyle
import java.util.Currency
import java.util.Locale
import java.util.UUID

/*
 * Shiftbloom's nurse tools (docs/NURSE-TOOLS.md parts 1 and 2): Hours and pay with
 * its settings and "Should I pick up this shift?" on Insights, and the licence and
 * certifications card on Learn. The engine and its sentences are in :core (NurseTools.kt).
 */

/** The pick-up screen's results, for tests. */
const val PICK_UP_RESULT_TAG = "pickUpResult"

/** "Jun 30, 2027". */
internal fun DayKey.mediumDate(locale: Locale = Locale.getDefault()): String =
    DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM).withLocale(locale).format(date)

/** 0 Monday .. 6 Sunday, as the phone names it: "Sunday". */
private fun weekdayName(day: Int, locale: Locale = Locale.getDefault()): String =
    java.time.DayOfWeek.of(day + 1).getDisplayName(TextStyle.FULL, locale)

/** The phone's currency sign, "$", or empty when there is none. */
private fun currencySymbol(locale: Locale = Locale.getDefault()): String =
    runCatching { Currency.getInstance(locale).getSymbol(locale) }.getOrDefault("")

private fun pickDate(context: android.content.Context, initial: DayKey, onPick: (DayKey) -> Unit) {
    DatePickerDialog(context, { _, y, m, d -> onPick(DayKey(y, m + 1, d)) }, initial.year, initial.month - 1, initial.day).show()
}

// ---------------------------------------------------------------------------------------------
// Hours and pay (Insights)
// ---------------------------------------------------------------------------------------------

/**
 * "Hours and pay" for the current pay period, from My shifts (past shifts in the roster count
 * too). Without a base rate it shows only hours and a row to add one.
 */
@Composable
fun HoursPayCard(
    settings: PaySettings,
    roster: ShiftRoster,
    today: DayKey,
    onOpenSettings: () -> Unit,
    onPickUp: () -> Unit,
    findings: NurseFindings = NurseFindings.bundled,
) {
    val context = LocalContext.current
    val insights = Burnout.section(NurseSection.INSIGHTS)
    val (start, end) = settings.currentPeriod(today)
    val periodShifts = remember(roster, start, end) { roster.shifts.filter { it.date in start..end }.map(PayShift::of) }
    val result = remember(periodShifts, settings) { NurseTools.pay(periodShifts, settings.rates) }
    val period = stringResource(R.string.pay_period, start.shortDate(), end.shortDate())
    BgCard(spacing = 10) {
        if (LocalDensity.current.fontScale >= 1.3f) {
            // Large text: the period goes under the title.
            Eyebrow(stringResource(R.string.pay_title), NurseSection.INSIGHTS)
            Text(period, color = insights.ink, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
        } else {
            Row(verticalAlignment = Alignment.Bottom) {
                Eyebrow(stringResource(R.string.pay_title), NurseSection.INSIGHTS, Modifier.weight(1f))
                Spacer(Modifier.width(8.dp))
                Text(period, color = insights.ink, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
            }
        }
        Column(Modifier.semantics(mergeDescendants = true) {}) {
            Text(NurseTools.hoursText(result.minutes), style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold)
            SecondaryText(NurseTools.regularOvertimeLine(result))
        }
        if (settings.hasRate) {
            Column(Modifier.semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(
                    NurseTools.aboutBeforeTax(formatMoney(result.totalCents)),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                )
                SecondaryText(NurseTools.ESTIMATE_LINE, small = true)
            }
        } else {
            NavRowText(NurseTools.ADD_RATE_LINE, onOpenSettings, color = insights.ink)
        }
        if (result.weeks.isNotEmpty()) {
            CardDivider()
            result.weeks.forEach { week ->
                val weekOf = settings.weekOf(periodShifts, week.week) ?: return@forEach
                Text(NurseTools.weekRow(weekOf.shortDate(), week), style = MaterialTheme.typography.bodyLarge)
            }
        }
        if (NurseTools.hasLongWeek(result)) {
            val today = Burnout.section(NurseSection.TODAY)
            val finding = (findings.hard + findings.good).firstOrNull { it.id == NurseTools.LONG_WEEKS_FINDING }
            Column(
                Modifier.fillMaxWidth().background(today.tint, RoundedCornerShape(14.dp)).padding(horizontal = 12.dp, vertical = 10.dp),
            ) {
                Text(NurseTools.LONG_WEEK_LINE, style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.text)
                finding?.let { f ->
                    Box(
                        Modifier.heightIn(min = 48.dp).clickable(role = Role.Button) { openUrl(context, f.url) },
                        contentAlignment = Alignment.CenterStart,
                    ) {
                        Text(
                            stringResource(R.string.chart_source, f.source),
                            style = MaterialTheme.typography.bodyMedium,
                            fontWeight = FontWeight.SemiBold,
                            color = today.ink,
                        )
                    }
                }
            }
        }
        PrimaryButton(stringResource(R.string.pay_pick_up), onPickUp)
        CardDivider()
        val settingsDescription = stringResource(R.string.pay_settings_cd)
        NavRowText(stringResource(R.string.pay_settings), onOpenSettings, Modifier.semantics { contentDescription = settingsDescription })
    }
}

/** A row that opens something, with a chevron and a 48dp touch target. */
@Composable
private fun NavRowText(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, color: Color = Color.Unspecified) {
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(text, Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge, color = color, fontWeight = if (color == Color.Unspecified) null else FontWeight.SemiBold)
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
    }
}

/** A value with minus and plus buttons (48dp), read out as it changes. */
@Composable
private fun Stepper(label: String, value: String, lessLabel: String, moreLabel: String, canLess: Boolean, canMore: Boolean, onLess: () -> Unit, onMore: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        FieldLabel(label)
        Row(verticalAlignment = Alignment.CenterVertically) {
            val colors = IconButtonDefaults.filledTonalIconButtonColors(
                containerColor = Burnout.currentSection?.tint ?: Burnout.colors.accent.copy(alpha = 0.18f),
                contentColor = Burnout.colors.text,
            )
            FilledTonalIconButton(onClick = onLess, enabled = canLess, colors = colors, modifier = Modifier.size(48.dp)) {
                Icon(painterResource(R.drawable.ic_remove), contentDescription = lessLabel)
            }
            Text(
                value,
                // Takes only the room the two buttons leave, so at large text the value wraps and the plus button stays on screen.
                modifier = Modifier.weight(1f, fill = false).padding(horizontal = 8.dp).widthIn(min = 120.dp).semantics { liveRegion = LiveRegionMode.Polite },
                textAlign = TextAlign.Center,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
            )
            FilledTonalIconButton(onClick = onMore, enabled = canMore, colors = colors, modifier = Modifier.size(48.dp)) {
                Icon(painterResource(R.drawable.ic_add), contentDescription = moreLabel)
            }
        }
    }
}

/** A money field in the phone's currency. [text] is what was typed. */
@Composable
private fun MoneyField(label: String, text: String, optional: Boolean, onChange: (String) -> Unit) {
    val symbol = remember { currencySymbol() }
    val invalid = parseAmount(text) == INVALID_AMOUNT
    OutlinedTextField(
        value = text,
        onValueChange = { onChange(it.take(10)) },
        label = { Text(label) },
        prefix = if (symbol.isNotEmpty()) ({ Text(symbol) }) else null,
        supportingText = when {
            invalid -> ({ Text(stringResource(R.string.pay_invalid_amount)) })
            optional -> ({ Text(stringResource(R.string.pay_optional)) })
            else -> null
        },
        isError = invalid,
        singleLine = true,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
        modifier = Modifier.fillMaxWidth(),
    )
}

/** "Pay settings", all optional. */
@Composable
fun PaySettingsScreen(saved: PaySettings?, today: DayKey, onSave: (PaySettings) -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    val initial = saved ?: PaySettings()
    var base by rememberSaveable { mutableStateOf(amountText(initial.baseRateCents)) }
    var evening by rememberSaveable { mutableStateOf(amountText(initial.eveningDiffCents.takeIf { it > 0 })) }
    var night by rememberSaveable { mutableStateOf(amountText(initial.nightDiffCents.takeIf { it > 0 })) }
    var weekend by rememberSaveable { mutableStateOf(amountText(initial.weekendDiffCents.takeIf { it > 0 })) }
    var unpaidBreak by rememberSaveable { mutableIntStateOf(initial.unpaidBreak) }
    var weekStarts by rememberSaveable { mutableIntStateOf(initial.weekStarts) }
    var periodWeeks by rememberSaveable { mutableIntStateOf(initial.periodWeeks) }
    var periodStart by rememberSaveable { mutableStateOf(initial.currentPeriodStart(today).toString()) }
    var overtime by rememberSaveable { mutableStateOf(initial.overtime) }
    val amounts = listOf(base, evening, night, weekend).map(::parseAmount)
    val valid = amounts.none { it == INVALID_AMOUNT }

    AppScreen(title = stringResource(R.string.pay_settings), onBack = onBack) {
        MoneyField(stringResource(R.string.pay_base_rate), base, optional = false) { base = it }
        MoneyField(stringResource(R.string.pay_evening_diff), evening, optional = true) { evening = it }
        MoneyField(stringResource(R.string.pay_night_diff), night, optional = true) { night = it }
        MoneyField(stringResource(R.string.pay_weekend_diff), weekend, optional = true) { weekend = it }
        val breakLabel = stringResource(R.string.pay_break)
        Stepper(
            breakLabel, stringResource(R.string.pay_break_minutes, unpaidBreak),
            stringResource(R.string.pay_break_less), stringResource(R.string.pay_break_more),
            canLess = unpaidBreak > 0, canMore = unpaidBreak < PaySettings.MAX_BREAK,
            onLess = { unpaidBreak = (unpaidBreak - 5).coerceAtLeast(0) },
            onMore = { unpaidBreak = (unpaidBreak + 5).coerceAtMost(PaySettings.MAX_BREAK) },
        )
        FieldLabel(stringResource(R.string.pay_week_starts))
        FlowRow2 {
            PaySettings.WEEK_START_CHOICES.forEach { day ->
                val name = weekdayName(day)
                ChoiceChip(name, selected = weekStarts == day) { weekStarts = day }
            }
        }
        FieldLabel(stringResource(R.string.pay_period_title))
        Segmented(
            listOf(1 to stringResource(R.string.pay_weekly), 2 to stringResource(R.string.pay_every_two)),
            periodWeeks,
            onSelect = { periodWeeks = it },
        )
        val startDay = DayKey.parse(periodStart) ?: today
        val startLabel = stringResource(R.string.pay_period_start)
        FieldLabel(startLabel)
        ValueChip(startDay.mediumDate(), stringResource(R.string.cred_change_date, "$startLabel, ${startDay.mediumDate()}")) {
            pickDate(context, startDay) { periodStart = it.toString() }
        }
        SwitchRow(stringResource(R.string.pay_overtime_switch), overtime) { overtime = it }
        SecondaryText(NurseTools.OVERTIME_RULES_LINE)
        PrimaryButton(
            stringResource(R.string.pay_save),
            {
                onSave(
                    PaySettings(
                        baseRateCents = amounts[0],
                        eveningDiffCents = amounts[1] ?: 0,
                        nightDiffCents = amounts[2] ?: 0,
                        weekendDiffCents = amounts[3] ?: 0,
                        unpaidBreak = unpaidBreak,
                        weekStarts = weekStarts,
                        overtime = overtime,
                        periodWeeks = periodWeeks,
                        periodStart = startDay,
                    ),
                )
                onBack()
            },
            enabled = valid,
        )
        SecondaryText(stringResource(R.string.pay_settings_private), small = true)
        SecondaryText(NurseTools.ESTIMATE_LINE, small = true)
    }
}

/** A selectable pill with a 48dp touch target. */
@Composable
private fun ChoiceChip(text: String, selected: Boolean, onClick: () -> Unit) {
    val section = Burnout.currentSection
    val shape = RoundedCornerShape(50)
    Box(
        Modifier
            .heightIn(min = 48.dp)
            .clip(shape)
            .background(if (selected) section?.tint ?: Burnout.colors.accent.copy(alpha = 0.18f) else Burnout.colors.card)
            .then(if (selected) Modifier else Modifier.background(Color.Transparent))
            .clickable(role = Role.Checkbox, onClick = onClick)
            .semantics { this.selected = selected }
            .padding(horizontal = 16.dp, vertical = 12.dp),
        contentAlignment = Alignment.Center,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (selected) {
                DecorativeIcon(R.drawable.ic_check_circle, Modifier.size(18.dp), tint = section?.ink ?: Burnout.colors.accent)
                Spacer(Modifier.width(6.dp))
            }
            Text(text, style = MaterialTheme.typography.bodyLarge, fontWeight = if (selected) FontWeight.SemiBold else null)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// "Should I pick up this shift?"
// ---------------------------------------------------------------------------------------------

/** The days the pick-up screen offers: the next 14 days, today first, that have no shift. */
fun pickUpDays(roster: ShiftRoster, today: DayKey): List<DayKey> = ShiftRoster.stripDays(today).filter { roster.on(it) == null }

/**
 * "Should I pick up this shift?": the nurse picks a free day, the kind and the times, and sees
 * the hours and pay it adds (with any overtime), the week before and after, the map line when
 * there is a map, the sleep plan and any My shifts alerts it would add.
 */
@Composable
fun PickUpScreen(
    roster: ShiftRoster,
    settings: PaySettings,
    map: NurseMapRecord,
    commute: Int,
    now: ZonedDateTime,
    initialDate: DayKey?,
    onAdd: (RosterShift) -> Unit,
    onBack: () -> Unit,
    onOpenSource: (String) -> Unit,
    initialKind: ShiftSleepKind = ShiftSleepKind.DAY,
) {
    val context = LocalContext.current
    val today = DayKey(now.toLocalDate())
    val days = remember(roster, today) { pickUpDays(roster, today) }
    var dateText by rememberSaveable { mutableStateOf((initialDate?.takeIf { it in days } ?: days.firstOrNull())?.toString()) }
    var kind by rememberSaveable { mutableStateOf(initialKind) }
    var times by rememberSaveable { mutableStateOf(ShiftSleepPlanner.defaultTimes(initialKind)) }
    val is24 = android.text.format.DateFormat.is24HourFormat(context)

    AppScreen(title = stringResource(R.string.pay_pick_up), onBack = onBack) {
        val date = dateText?.let(DayKey::parse)
        if (date == null) {
            Text(stringResource(R.string.pickup_no_days), style = MaterialTheme.typography.bodyLarge)
            LinkButton(stringResource(R.string.pickup_not_now), onBack)
            return@AppScreen
        }
        FieldLabel(stringResource(R.string.pickup_day))
        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            days.forEach { d -> ChoiceChip(d.dayLabel(), selected = d == date) { dateText = d.toString() } }
        }
        FieldLabel(stringResource(R.string.pickup_kind))
        val kinds = ShiftSleepKind.entries.map { it to stringResource(it.label()) }
        val select = { chosen: ShiftSleepKind ->
            if (chosen != kind) times = ShiftSleepPlanner.defaultTimes(chosen)
            kind = chosen
        }
        if (LocalDensity.current.fontScale >= 1.3f) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) { kinds.forEach { (value, label) -> OptionRow(label, value == kind) { select(value) } } }
        } else {
            Segmented(kinds, kind, onSelect = select)
        }
        val (start, end) = times
        fun timeText(minute: Int) = reminderTimeText(context, timeOfShiftMinute(date, 0, minute, now))
        val startsLabel = stringResource(R.string.sleep_starts)
        val endsLabel = stringResource(R.string.sleep_ends)
        FlowRow2 {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                FieldLabel(startsLabel)
                ValueChip(timeText(start), stringResource(R.string.sleep_change_time, "$startsLabel, ${timeText(start)}")) {
                    TimePickerDialog(context, { _, h, m -> times = h * 60 + m to times.second }, start / 60, start % 60, is24).show()
                }
            }
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                FieldLabel(endsLabel)
                ValueChip(timeText(end), stringResource(R.string.sleep_change_time, "$endsLabel, ${timeText(end)}")) {
                    TimePickerDialog(context, { _, h, m -> times = times.first to h * 60 + m }, end / 60, end % 60, is24).show()
                }
            }
        }
        val extra = RosterShift(date, kind, start, end)
        val plan = ShiftSleepPlanner.plan(kind, start, end, commute)
        if (plan == null) {
            Text(
                stringResource(R.string.sleep_invalid),
                style = MaterialTheme.typography.bodyLarge,
                fontWeight = FontWeight.SemiBold,
                color = Burnout.colors.warm,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        } else {
            val result = remember(roster, extra, settings, map.profile) {
                NurseTools.extraShift(map.profile, roster.shifts.map(PayShift::of), PayShift.of(extra), settings.rates)
            }
            val money = if (settings.hasRate) formatMoney(result.addedCents) else null
            val insights = Burnout.section(NurseSection.INSIGHTS)
            Column(
                Modifier
                    .fillMaxWidth()
                    .testTag(PICK_UP_RESULT_TAG)
                    .background(insights.tint, RoundedCornerShape(18.dp))
                    .semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite }
                    .padding(18.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Text(NurseTools.extraHoursLine(result, money), style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                NurseTools.extraOvertimeLine(result)?.let { Text(it, style = MaterialTheme.typography.bodyLarge) }
                Text(NurseTools.extraWeekLine(result), style = MaterialTheme.typography.bodyLarge)
                NurseTools.extraMapLine(result)?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.text) }
                if (money != null) SecondaryText(NurseTools.ESTIMATE_LINE, small = true)
            }
            // The alerts this shift would add to My shifts.
            val before = remember(roster, commute, today) { ShiftSchedule.alerts(roster.schedule(today, commute)) { today.adding(it).weekdayLong() }.map { it.text }.toSet() }
            val added = remember(roster, extra, commute, today) {
                ShiftSchedule.alerts(roster.setting(date, extra).schedule(today, commute)) { today.adding(it).weekdayLong() }.filter { it.text !in before }
            }
            if (added.isNotEmpty()) {
                FieldLabel(stringResource(R.string.pickup_alerts))
                added.forEach { AlertRow(it, onOpenSource) }
            }
            FieldLabel(stringResource(R.string.pickup_sleep))
            Timeline(plan, date, { minute -> reminderTimeText(context, timeOfShiftMinute(date, 0, minute, now)) }, onOpenSource)
            PrimaryButton(stringResource(R.string.pickup_add), {
                onAdd(extra)
                onBack()
            })
        }
        LinkButton(stringResource(R.string.pickup_not_now), onBack, Modifier.align(Alignment.CenterHorizontally))
        SecondaryText(NurseTools.PICK_UP_FOOTER)
    }
}

// ---------------------------------------------------------------------------------------------
// Licence and certifications (Learn)
// ---------------------------------------------------------------------------------------------

/** The chip's colour: red-orange when expired, the Today ink when due soon, the Learn ink when upcoming, otherwise secondary text. */
@Composable
private fun CredentialState.color(): Color = when (this) {
    CredentialState.EXPIRED -> Burnout.colors.warm
    CredentialState.DUE_SOON -> Burnout.section(NurseSection.TODAY).ink
    CredentialState.UPCOMING -> Burnout.section(NurseSection.LEARN).ink
    CredentialState.OK -> Burnout.colors.secondaryText
}

@Composable
private fun StatusChip(status: CredentialStatus) {
    val color = status.state.color()
    Box(
        Modifier
            .background(color.copy(alpha = 0.12f), RoundedCornerShape(50))
            .padding(horizontal = 10.dp, vertical = 3.dp),
    ) {
        Text(NurseTools.chipText(status), color = color, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun CeProgress(status: CredentialStatus, required: Double) {
    val ink = Burnout.section(NurseSection.LEARN)
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        LinearProgressIndicator(
            progress = { (status.ceHours / required).toFloat().coerceIn(0f, 1f) },
            modifier = Modifier.fillMaxWidth().height(6.dp).clearAndSetSemantics {},
            color = ink.ink,
            trackColor = ink.tint,
            drawStopIndicator = {},
        )
        Text(NurseTools.ceProgress(status, required), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.secondaryText)
    }
}

/**
 * "My license and certifications": one row per credential, sorted by expiration; or the empty
 * state with "Add". [readOnly] (Your Shiftbloom without a plan, docs/SHIFTBLOOM-TRUST.md SB-04):
 * each row opens its detail read-only, Add is hidden, and one line says editing is part of a
 * plan. Reminders already set keep firing.
 */
@Composable
fun CredentialsCard(
    record: NurseToolsRecord,
    today: DayKey,
    onAdd: () -> Unit,
    onOpen: (String) -> Unit,
    readOnly: Boolean = false,
    onSeePlans: () -> Unit = {},
) {
    BgCard(spacing = 10) {
        Eyebrow(stringResource(R.string.cred_title), NurseSection.LEARN)
        val credentials = record.sortedCredentials
        if (readOnly) {
            if (credentials.isEmpty()) Text(stringResource(R.string.cred_empty), style = MaterialTheme.typography.bodyLarge)
            credentials.forEachIndexed { i, credential ->
                if (i > 0) CardDivider()
                CredentialRow(credential, record.status(credential, today)) { onOpen(credential.id) }
            }
            CardDivider()
            ReadOnlyRow(onSeePlans)
            return@BgCard
        }
        if (credentials.isEmpty()) {
            Text(stringResource(R.string.cred_empty), style = MaterialTheme.typography.bodyLarge)
            PrimaryButton(stringResource(R.string.cred_add), onAdd)
            return@BgCard
        }
        credentials.forEachIndexed { i, credential ->
            if (i > 0) CardDivider()
            CredentialRow(credential, record.status(credential, today)) { onOpen(credential.id) }
        }
        CardDivider()
        val ink = Burnout.section(NurseSection.LEARN).ink
        Row(
            Modifier.fillMaxWidth().heightIn(min = 48.dp).clickable(role = Role.Button, onClick = onAdd).padding(vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            DecorativeIcon(R.drawable.ic_add, Modifier.size(20.dp), tint = ink)
            Spacer(Modifier.width(10.dp))
            Text(stringResource(R.string.cred_add), color = ink, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun CredentialRow(credential: Credential, status: CredentialStatus, onClick: (() -> Unit)?) {
    val expires = stringResource(R.string.cred_expires, credential.expires.mediumDate())
    val required = credential.ceHoursRequired
    val description = stringResource(
        R.string.cred_row_cd, credential.name, "$expires, ${NurseTools.chipText(status)}",
        required?.let { NurseTools.ceProgress(status, it) }.orEmpty(),
    ).trimEnd(' ', '.')
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .then(
                if (onClick != null) {
                    Modifier.clickable(role = Role.Button, onClick = onClick).clearAndSetSemantics {
                        contentDescription = description
                        role = Role.Button
                        onClick { onClick(); true }
                    }
                } else {
                    Modifier.clearAndSetSemantics { contentDescription = description }
                },
            )
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(credential.name, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            FlowRow2 {
                Text(expires, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.align(Alignment.CenterVertically))
                StatusChip(status)
            }
            if (required != null) CeProgress(status, required)
        }
        if (onClick != null) {
            Spacer(Modifier.width(8.dp))
            DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
        }
    }
}

/** Add a licence or certification: a quick pick or any name, the expiry date and optional CE. */
@Composable
fun AddCredentialScreen(today: DayKey, onSave: (Credential) -> Unit, onBack: () -> Unit) {
    val context = LocalContext.current
    var name by rememberSaveable { mutableStateOf("") }
    var expires by rememberSaveable { mutableStateOf(today.adding(365).toString()) }
    var ceText by rememberSaveable { mutableStateOf("") }
    var cycle by rememberSaveable { mutableIntStateOf(Credential.DEFAULT_CYCLE) }
    val requestNotifications = rememberNotificationPermissionRequest { }
    val ceHours = ceText.replace(',', '.').toDoubleOrNull()?.takeIf { it > 0 }
    val ceInvalid = ceText.isNotBlank() && ceHours == null
    AppScreen(title = stringResource(R.string.cred_add_title), onBack = onBack) {
        FlowRow2 {
            Credential.QUICK_PICKS.forEach { pick -> ChoiceChip(pick, selected = name == pick) { name = pick } }
        }
        OutlinedTextField(
            value = name,
            onValueChange = { name = it.take(Credential.MAX_NAME) },
            label = { Text(stringResource(R.string.cred_name)) },
            singleLine = true,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
            modifier = Modifier.fillMaxWidth(),
        )
        val expiryLabel = stringResource(R.string.cred_expires_on)
        val day = DayKey.parse(expires) ?: today
        FieldLabel(expiryLabel)
        ValueChip(day.mediumDate(), stringResource(R.string.cred_change_date, "$expiryLabel, ${day.mediumDate()}")) {
            pickDate(context, day) { expires = it.toString() }
        }
        FieldLabel(stringResource(R.string.cred_ce_optional))
        OutlinedTextField(
            value = ceText,
            onValueChange = { ceText = it.filter { c -> c.isDigit() || c == '.' || c == ',' }.take(6) },
            label = { Text(stringResource(R.string.cred_ce_hours_needed)) },
            singleLine = true,
            isError = ceInvalid,
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
            modifier = Modifier.fillMaxWidth(),
        )
        Stepper(
            stringResource(R.string.cred_cycle), stringResource(R.string.cred_cycle_years, cycle),
            stringResource(R.string.cred_cycle_less), stringResource(R.string.cred_cycle_more),
            canLess = cycle > 1, canMore = cycle < 10, onLess = { cycle -= 1 }, onMore = { cycle += 1 },
        )
        SecondaryText(stringResource(R.string.cred_help))
        PrimaryButton(
            stringResource(R.string.cred_save),
            {
                onSave(Credential(UUID.randomUUID().toString(), name.trim(), day, ceHours, cycle))
                // Reminders are on by default: ask for notifications once.
                requestNotifications()
                onBack()
            },
            enabled = name.isNotBlank() && !ceInvalid,
        )
    }
}

/**
 * A credential's detail: the expiry and the cycle, the CE entries in this cycle with "Add CE
 * hours", the pace line, the reminder switch, "Renewed" and "Delete". [readOnly] (Your
 * Shiftbloom without a plan, SB-04): everything shows, but "Add CE hours", the switch, "Renewed"
 * and "Delete" are hidden; the reminder line stays while its reminders are on, and one line says
 * editing is part of a plan.
 */
@Composable
fun CredentialDetailScreen(
    credential: Credential,
    record: NurseToolsRecord,
    today: DayKey,
    onAddCe: (CeEntry) -> Unit,
    onRenew: (DayKey) -> Unit,
    onDelete: () -> Unit,
    onSetReminders: (Boolean) -> Boolean,
    onBack: () -> Unit,
    readOnly: Boolean = false,
    onSeePlans: () -> Unit = {},
) {
    val context = LocalContext.current
    val status = record.status(credential, today)
    var addingCe by rememberSaveable { mutableStateOf(false) }
    var confirmDelete by rememberSaveable { mutableStateOf(false) }
    AppScreen(title = credential.name, onBack = onBack) {
        BgCard(spacing = 10) {
            Eyebrow(stringResource(R.string.cred_title), NurseSection.LEARN)
            FlowRow2 {
                Text(
                    stringResource(R.string.cred_expires, credential.expires.mediumDate()),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.align(Alignment.CenterVertically),
                )
                StatusChip(status)
            }
            SecondaryText(stringResource(R.string.cred_cycle_line, credential.cycleYears))
            credential.ceHoursRequired?.let { CeProgress(status, it) }
            NurseTools.paceLine(status)?.let { Text(it, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold) }
        }
        BgCard(spacing = 8) {
            Eyebrow(stringResource(R.string.cred_ce_title), NurseSection.LEARN)
            val entries = record.cycleEntries(credential)
            if (entries.isEmpty()) SecondaryText(stringResource(R.string.cred_ce_none))
            entries.forEachIndexed { i, entry ->
                if (i > 0) CardDivider()
                Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}.padding(vertical = 4.dp), verticalAlignment = Alignment.Top) {
                    Column(Modifier.weight(1f)) {
                        Text(entry.title.ifBlank { entry.date.mediumDate() }, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                        SecondaryText(listOf(entry.date.mediumDate(), entry.provider).filter { it.isNotBlank() }.joinToString(", "))
                    }
                    Spacer(Modifier.width(8.dp))
                    Text(stringResource(R.string.cred_ce_hours, NurseTools.ceNumber(entry.hours)), style = MaterialTheme.typography.bodyLarge)
                }
            }
            if (!readOnly) PrimaryButton(stringResource(R.string.cred_add_ce), { addingCe = true })
        }
        if (readOnly) {
            CredentialReadOnlyFooter(credential, onSeePlans)
            return@AppScreen
        }
        BgCard(spacing = 4) {
            var on by remember(credential.reminders) { mutableStateOf(credential.reminders) }
            val request = rememberNotificationPermissionRequest { allowed -> on = allowed && onSetReminders(true) }
            SwitchRow(stringResource(R.string.cred_reminders), on) { checked ->
                if (checked) request() else {
                    onSetReminders(false)
                    on = false
                }
            }
            // SB-06a: 9:00 in the phone's own clock format.
            SecondaryText(stringResource(R.string.cred_reminders_line_nurse, formatTime(LocalContext.current, 9, 0)), small = true)
        }
        PrimaryButton(stringResource(R.string.cred_renewed), {
            pickDate(context, NurseTools.addYears(credential.expires, credential.cycleYears)) { onRenew(it) }
        })
        LinkButton(stringResource(R.string.cred_delete), { confirmDelete = true }, Modifier.align(Alignment.CenterHorizontally), color = Burnout.colors.warm)
        SecondaryText(stringResource(R.string.cred_help), small = true)
    }
    if (addingCe) {
        AddCeSheet(today, onDismiss = { addingCe = false }) { title, provider, hours, date ->
            onAddCe(CeEntry(UUID.randomUUID().toString(), credential.id, date, title, provider, hours))
            addingCe = false
        }
    }
    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text(stringResource(R.string.cred_delete_title, credential.name)) },
            text = { Text(stringResource(R.string.cred_delete_body)) },
            confirmButton = {
                TextButton(onClick = {
                    confirmDelete = false
                    onDelete()
                    onBack()
                }) { Text(stringResource(R.string.cred_delete), color = Burnout.colors.warm) }
            },
            dismissButton = { TextButton(onClick = { confirmDelete = false }) { Text(stringResource(R.string.cancel)) } },
        )
    }
}

/** The read-only detail's end: the reminder line while its reminders are on, and "See plans". */
@Composable
private fun CredentialReadOnlyFooter(credential: Credential, onSeePlans: () -> Unit) {
    BgCard(spacing = 8) {
        if (credential.reminders) {
            SecondaryText(stringResource(R.string.cred_reminders_line_nurse, formatTime(LocalContext.current, 9, 0)), small = true)
            CardDivider()
        }
        ReadOnlyRow(onSeePlans)
    }
    SecondaryText(stringResource(R.string.cred_help), small = true)
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AddCeSheet(today: DayKey, onDismiss: () -> Unit, onSave: (String, String, Double, DayKey) -> Unit) {
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
        containerColor = Burnout.colors.card,
    ) {
        Column(Modifier.verticalScroll(rememberScrollState()).navigationBarsPadding().imePadding()) {
            AddCeContent(today, onSave)
        }
    }
}

/** "Add CE hours": title, provider, hours to the quarter hour and the date. */
@Composable
fun AddCeContent(today: DayKey, onSave: (String, String, Double, DayKey) -> Unit) {
    val context = LocalContext.current
    var title by rememberSaveable { mutableStateOf("") }
    var provider by rememberSaveable { mutableStateOf("") }
    var quarters by rememberSaveable { mutableIntStateOf(4) }
    var date by rememberSaveable { mutableStateOf(today.toString()) }
    val day = DayKey.parse(date) ?: today
    Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp).padding(bottom = 24.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Text(stringResource(R.string.cred_add_ce), style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
        OutlinedTextField(
            title, { title = it.take(CeEntry.MAX_TEXT) }, label = { Text(stringResource(R.string.cred_ce_course)) }, singleLine = true,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences), modifier = Modifier.fillMaxWidth(),
        )
        OutlinedTextField(
            provider, { provider = it.take(CeEntry.MAX_TEXT) }, label = { Text(stringResource(R.string.cred_ce_provider)) }, singleLine = true,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words), modifier = Modifier.fillMaxWidth(),
        )
        Stepper(
            stringResource(R.string.cred_ce_hours_field), stringResource(R.string.cred_ce_hours, NurseTools.ceNumber(quarters / 4.0)),
            stringResource(R.string.cred_ce_less), stringResource(R.string.cred_ce_more),
            canLess = quarters > 1, canMore = quarters < 400, onLess = { quarters -= 1 }, onMore = { quarters += 1 },
        )
        val dateLabel = stringResource(R.string.cred_ce_date)
        FieldLabel(dateLabel)
        ValueChip(day.mediumDate(), stringResource(R.string.cred_change_date, "$dateLabel, ${day.mediumDate()}")) {
            pickDate(context, day) { date = it.toString() }
        }
        PrimaryButton(stringResource(R.string.cred_save), { onSave(title.trim(), provider.trim(), CeEntry.quarterHours(quarters / 4.0), day) })
    }
}
