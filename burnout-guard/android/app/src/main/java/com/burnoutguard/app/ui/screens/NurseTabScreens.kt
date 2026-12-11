package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import com.burnoutguard.app.nextScheduledShift
import com.burnoutguard.app.rosterShift
import com.burnoutguard.core.RosterShift
import com.burnoutguard.core.ShiftRoster
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.PlannerReminder
import com.burnoutguard.app.R
import com.burnoutguard.app.reminders.PlannerReminderResult
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.NurseTabScreen
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SectionRowTile
import com.burnoutguard.app.ui.components.SectionTile
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.GoodThingsEntry
import com.burnoutguard.core.MilestoneResult
import com.burnoutguard.core.MonthRecap
import com.burnoutguard.core.NurseMapResult
import com.burnoutguard.core.NurseFindings
import com.burnoutguard.core.Outlook
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.PaySettings
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.TrendReport
import com.burnoutguard.core.WeekReview
import com.burnoutguard.core.WhatIfKind
import java.time.ZonedDateTime

/*
 * Shiftbloom's Sleep, Insights and Learn tabs (docs/NURSE-NAV.md §4 and §5). Each
 * is an existing screen's content under its section's header.
 */

// ---------------------------------------------------------------------------------------------
// Sleep
// ---------------------------------------------------------------------------------------------

/** The shift counts for "Your shifts lately": null when no check-in in the last 7 days answered the shift question. */
fun shiftsLately(checkIns: List<CheckIn>, today: DayKey): WeekReview? {
    val answered = checkIns.any { today.daysSince(it.day) in 0..6 && it.shift != null }
    return if (answered) WeekReview.make(checkIns, today = today) else null
}

/** The Sleep tab: the shift sleep planner, then "Your shifts lately". Without access, a card that opens the paywall. */
@Composable
fun SleepTabScreen(
    saved: ShiftSleepSettings?,
    latestShift: ShiftType?,
    hasAccess: Boolean,
    onChange: (ShiftSleepSettings) -> Map<PlannerReminder, PlannerReminderResult>,
    onOpenSource: (String) -> Unit,
    onSeePlans: () -> Unit,
    onOpenSettings: () -> Unit,
    /** From [shiftsLately]. */
    lately: WeekReview?,
    now: ZonedDateTime = ZonedDateTime.now(),
    /** My shifts (docs/NURSE-SHIFTS.md): the saved roster, from yesterday on. */
    roster: ShiftRoster = ShiftRoster(),
    onSaveShift: (DayKey, RosterShift?) -> Unit = { _, _ -> },
    onSetShiftReminders: (Boolean) -> Boolean = { false },
    /** "Thinking of picking it up?" in the day sheet of a day with no shift. */
    onPickUp: ((DayKey) -> Unit)? = null,
    /** My shifts' "Import from your calendar" and "Add to your calendar" (docs/NURSE-CALENDAR.md); null hides each row. */
    onImportCalendar: (() -> Unit)? = null,
    onExportCalendar: (() -> Unit)? = null,
    /** My shifts' "Thinking of picking up a shift?" (docs/SHIFTBLOOM-FIRST-WEEK.md E.19); null hides it. */
    onPickUpAny: (() -> Unit)? = null,
    /** The one-time Next shift widget tip, after the first shift saved; null hides it. */
    onDismissWidgetTip: (() -> Unit)? = null,
    /** SB-01: an alert's "Sources: A and B" row. */
    onOpenSources: (List<String>) -> Unit = { ids -> ids.firstOrNull()?.let(onOpenSource) },
) {
    NurseTabScreen(
        NurseSection.SLEEP,
        title = stringResource(R.string.tab_sleep),
        subtitle = stringResource(R.string.header_sleep_subtitle),
        onOpenSettings = onOpenSettings,
        illustration = Illustration.NIGHT_SHIFT,
    ) {
        if (!hasAccess) {
            BgCard(spacing = 12) {
                Eyebrow(stringResource(R.string.tab_sleep), NurseSection.SLEEP)
                Text(stringResource(R.string.sleep_locked_title), style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
                Text(stringResource(R.string.sleep_locked_line), style = MaterialTheme.typography.bodyLarge)
                PrimaryButton(stringResource(R.string.sleep_locked_button), onSeePlans)
            }
            return@NurseTabScreen
        }
        val commute = saved?.commute ?: ShiftSleepSettings.DEFAULT_COMMUTE
        var load by remember { mutableStateOf<PlannerLoad?>(null) }
        MyShiftsCard(
            roster = roster,
            commute = commute,
            now = now,
            onSaveShift = onSaveShift,
            onSetReminders = onSetShiftReminders,
            onLoadShift = { load = PlannerLoad(it, (load?.id ?: 0) + 1) },
            onOpenSource = onOpenSource,
            onPickUp = onPickUp,
            onImport = onImportCalendar,
            onExport = onExportCalendar,
            onPickUpAny = onPickUpAny,
            onDismissWidgetTip = onDismissWidgetTip,
            onOpenSources = onOpenSources,
        )
        val next = nextScheduledShift(roster, commute, now)?.rosterShift(DayKey(now.toLocalDate()))
        ShiftSleepContent(saved, latestShift, onChange, onOpenSource, now, nextScheduled = next, load = load)
        if (lately != null) ShiftsLatelyCard(lately)
    }
}

@Composable
private fun ShiftsLatelyCard(review: WeekReview) {
    BgCard(spacing = 0) {
        Eyebrow(stringResource(R.string.sleep_lately_title), NurseSection.SLEEP, Modifier.padding(bottom = 6.dp))
        LatelyRow(R.drawable.ic_clock, stringResource(R.string.sleep_lately_shifts, review.shiftsWorked))
        CardDivider()
        LatelyRow(R.drawable.ic_moon, stringResource(R.string.sleep_lately_nights, review.nightShifts))
        CardDivider()
        LatelyRow(R.drawable.ic_calendar, stringResource(R.string.sleep_lately_long, review.longShifts))
        if (review.lunchAnswered > 0) {
            CardDivider()
            LatelyRow(R.drawable.ic_coffee, stringResource(R.string.sleep_lately_meals, review.lunchBreakDays, review.lunchAnswered))
        }
    }
}

@Composable
private fun LatelyRow(icon: Int, text: String) {
    val colors = Burnout.section(NurseSection.SLEEP)
    Row(Modifier.padding(vertical = 10.dp).semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(32.dp).background(colors.tint, CircleShape), contentAlignment = Alignment.Center) {
            DecorativeIcon(icon, Modifier.size(18.dp), tint = colors.ink)
        }
        Spacer(Modifier.width(12.dp))
        Text(text, style = MaterialTheme.typography.bodyLarge)
    }
}

// ---------------------------------------------------------------------------------------------
// Insights
// ---------------------------------------------------------------------------------------------

/** Insights shows Trends or Outlook. */
enum class InsightsPage { TRENDS, OUTLOOK }

@Composable
fun InsightsTabScreen(
    page: InsightsPage,
    onPage: (InsightsPage) -> Unit,
    onOpenSettings: () -> Unit,
    checkIns: List<CheckIn>,
    today: DayKey,
    report: TrendReport,
    weekReview: WeekReview?,
    onOpenWeekReview: () -> Unit,
    outlook: Outlook,
    savedField: String,
    onHowItWorks: () -> Unit,
    onOpenWhatIf: (WhatIfKind) -> Unit,
    onOpenSource: (String) -> Unit,
    /** Your month (docs/NURSE-MONTH.md part 1): the saved good things, the breathing log and the map results. */
    goodThings: List<GoodThingsEntry> = emptyList(),
    sessions: List<DayKey> = emptyList(),
    mapResults: List<NurseMapResult> = emptyList(),
    /** Hours and pay (docs/NURSE-TOOLS.md part 1), for subscribers: null hides the card. */
    pay: PaySettings? = null,
    roster: ShiftRoster = ShiftRoster(),
    onOpenPaySettings: () -> Unit = {},
    onPickUp: () -> Unit = {},
    /** Saved "After a hard shift" dates, for Your month. */
    hardShifts: List<DayKey> = emptyList(),
    /** Milestones (docs/NURSE-CALENDAR.md part 3), for subscribers: null hides the card. */
    milestones: MilestoneResult? = null,
    seenMilestones: List<String> = emptyList(),
    /** Care points (docs/NURSE-PROGRESS.md §5), for subscribers: null hides the Your progress tile. */
    progress: com.burnoutguard.core.CareProgress? = null,
    onOpenProgress: () -> Unit = {},
) {
    NurseTabScreen(
        NurseSection.INSIGHTS,
        title = stringResource(R.string.tab_insights),
        subtitle = stringResource(R.string.header_insights_subtitle),
        onOpenSettings = onOpenSettings,
    ) {
        val recap = remember(today, checkIns, goodThings, sessions, mapResults, hardShifts) {
            MonthRecap.make(today, checkIns, goodThings, sessions, mapResults, hardShifts)
        }
        MonthRecapCard(recap, mapLatest = mapResults.lastOrNull())
        progress?.let {
            com.burnoutguard.app.ui.components.SectionRowTile(
                stringResource(R.string.progress_title), R.drawable.ic_leaf, NurseSection.TODAY, onOpenProgress,
                line = "${it.levelName}, ${com.burnoutguard.core.NurseProgress.streakText(it.streak)}",
            )
        }
        milestones?.let { MilestonesCard(it, seenMilestones) }
        pay?.let { HoursPayCard(it, roster, today, onOpenPaySettings, onPickUp) }
        Segmented(
            options = listOf(InsightsPage.TRENDS to stringResource(R.string.tab_trends), InsightsPage.OUTLOOK to stringResource(R.string.tab_outlook)),
            selected = page,
            onSelect = onPage,
        )
        when (page) {
            InsightsPage.TRENDS -> TrendsContent(checkIns, today, report, weekReview, onOpenWeekReview, showBurnoutMap = false)
            InsightsPage.OUTLOOK -> {
                // E.18: a run of nights or a short gap in the next 7 days of My shifts.
                val headsUp = remember(roster, today) {
                    com.burnoutguard.core.FirstWeek.outlookHeadsUp(roster.schedule(today, ShiftSleepSettings.DEFAULT_COMMUTE))
                }
                OutlookContent(outlook, savedField, onHowItWorks, onOpenWhatIf, onOpenSource, headsUp = headsUp)
            }
        }
    }
}

/**
 * "Your month": the month so far on the Insights tint, with the title and month name in the
 * Insights ink, the headline in bold and the rows as label (secondary) and value (primary).
 * TalkBack reads it as one summary. With a map score row, the latest score with its check and
 * date ("Your score: 54 (Full check, Nov 28).", SB-02) follows the rows.
 */
@Composable
fun MonthRecapCard(recap: MonthRecap, modifier: Modifier = Modifier, mapLatest: com.burnoutguard.core.NurseMapResult? = null) {
    val colors = Burnout.section(NurseSection.INSIGHTS)
    val scoreLine = mapLatest?.takeIf { recap.rows.any { it.label == MonthRecap.MAP_LABEL } }?.let { scoreLineText(it) }
    val summary = listOfNotNull(recap.accessibilitySummary, scoreLine).joinToString(" ")
    Column(
        modifier
            .fillMaxWidth()
            .background(colors.tint, RoundedCornerShape(18.dp))
            .clearAndSetSemantics { contentDescription = summary }
            .padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                stringResource(R.string.month_title),
                Modifier.weight(1f),
                color = colors.ink,
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.Bold,
            )
            Spacer(Modifier.width(8.dp))
            Text(recap.monthName, color = colors.ink, style = MaterialTheme.typography.labelLarge, fontWeight = FontWeight.Bold)
        }
        if (!recap.isEarly) {
            Text(recap.headline, color = Burnout.colors.text, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
        }
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            recap.rows.forEach { row ->
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top) {
                    // The label keeps its natural width (up to a cap), so long values wrap less.
                    Text(
                        row.label,
                        Modifier.widthIn(max = 150.dp),
                        color = Burnout.colors.secondaryText,
                        style = MaterialTheme.typography.bodyMedium,
                    )
                    Spacer(Modifier.width(12.dp))
                    Text(
                        row.value,
                        Modifier.weight(1f),
                        color = Burnout.colors.text,
                        style = MaterialTheme.typography.bodyMedium,
                        textAlign = TextAlign.End,
                    )
                }
            }
        }
        scoreLine?.let { Text(it, color = Burnout.colors.secondaryText, style = MaterialTheme.typography.bodyMedium) }
        if (recap.isEarly) {
            Text(recap.headline, color = Burnout.colors.secondaryText, style = MaterialTheme.typography.bodyMedium)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Learn
// ---------------------------------------------------------------------------------------------

@Composable
fun LearnTabScreen(
    onOpenSettings: () -> Unit,
    onOpenGoodNews: () -> Unit,
    onOpenHardTruths: () -> Unit,
    onOpenResearch: () -> Unit,
    onOpenArticle: (String) -> Unit,
    onOpenSource: (String) -> Unit,
    onOpenWhatHelps: () -> Unit,
    onOpenShiftSleep: () -> Unit,
    findings: NurseFindings = NurseFindings.bundled,
    /** My licence and certifications (docs/NURSE-TOOLS.md part 2), for subscribers: null hides the card. */
    tools: NurseToolsRecord? = null,
    today: DayKey = DayKey.today(),
    onAddCredential: () -> Unit = {},
    onOpenCredential: (String) -> Unit = {},
) {
    NurseTabScreen(
        NurseSection.LEARN,
        title = stringResource(R.string.tab_learn),
        subtitle = stringResource(R.string.header_learn_subtitle),
        onOpenSettings = onOpenSettings,
        illustration = Illustration.TEAM,
    ) {
        tools?.let { CredentialsCard(it, today, onAddCredential, onOpenCredential) }
        Row(Modifier.height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            SectionTile(
                stringResource(R.string.findings_good), R.drawable.ic_sparkle, NurseSection.INSIGHTS, onOpenGoodNews,
                Modifier.weight(1f).fillMaxHeight(),
                line = pluralStringResource(R.plurals.learn_findings_count, findings.good.size, findings.good.size),
            )
            SectionTile(
                stringResource(R.string.findings_hard), R.drawable.ic_heart, NurseSection.TODAY, onOpenHardTruths,
                Modifier.weight(1f).fillMaxHeight(),
                line = pluralStringResource(R.plurals.learn_findings_count, findings.hard.size, findings.hard.size),
            )
        }
        SectionRowTile(stringResource(R.string.learn_research_tile), R.drawable.ic_trends, NurseSection.LEARN, onOpenResearch)
        LibraryContent(onOpenArticle, onOpenSource, onOpenResearch = null, onOpenWhatHelps = onOpenWhatHelps, onOpenShiftSleep = onOpenShiftSleep)
    }
}

/** "Good news" or "Hard truths": that half of the findings. */
@Composable
fun FindingsScreen(good: Boolean, onBack: () -> Unit, findings: NurseFindings = NurseFindings.bundled) {
    AppScreen(title = stringResource(if (good) R.string.findings_good else R.string.findings_hard), onBack = onBack) {
        (if (good) findings.good else findings.hard).forEach { FindingCard(it, good) }
        SecondaryText(findings.note, small = true)
        WellnessDisclaimer()
    }
}
