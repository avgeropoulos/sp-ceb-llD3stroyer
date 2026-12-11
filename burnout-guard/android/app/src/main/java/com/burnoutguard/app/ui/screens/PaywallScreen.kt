package com.burnoutguard.app.ui.screens

import androidx.compose.foundation.border
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.billing.Plan
import com.burnoutguard.app.billing.ProductsState
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.billing.yearlySavingsPercent
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapProjection
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.ProjectionScenarioId

// Shown only until Google Play's prices load. Shiftbloom has its own prices
// (docs/PRODUCT-nurse.md "Nurse pricing on the paywall").
private val FALLBACK_YEARLY get() = if (AppEdition.isNurse) "$59.99" else "$99.00"
private val FALLBACK_MONTHLY get() = if (AppEdition.isNurse) "$6.99" else "$9.99"
private val FALLBACK_PER_MONTH get() = if (AppEdition.isNurse) "$5.00" else "$8.25"

/** Shiftbloom's saving with the fallback prices: $59.99 against 12 x $6.99. */
private const val NURSE_FALLBACK_SAVINGS = 28

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun PaywallScreen(
    plans: List<Plan>,
    isPurchasing: Boolean,
    errorMessage: String?,
    showDebugBypass: Boolean,
    onPurchase: (basePlanId: String) -> Unit,
    onReload: () -> Unit,
    onRestore: () -> Unit,
    onOpenTerms: () -> Unit,
    onOpenPrivacy: () -> Unit,
    onDebugBypass: () -> Unit,
    onDismissError: () -> Unit,
    onBack: (() -> Unit)? = null,
    /**
     * Shiftbloom: the burnout map, for the personal header ("Your 12-week plan
     * is ready", docs/NURSE-HOOK.md part 2) once there is a result. Ignored in Burnout Guard.
     */
    nurseMap: NurseMapRecord = NurseMapRecord(),
    /** The day the plan's 12 weeks count from. */
    today: DayKey = DayKey.today(),
    /** Shiftbloom: opens "After a hard shift", free for everyone (null hides the row). */
    onAfterHardShift: (() -> Unit)? = null,
    /** Shiftbloom: where loading the prices stands (SB-08). */
    productsState: ProductsState = if (plans.isEmpty()) ProductsState.LOADING else ProductsState.LOADED,
    /** Shiftbloom: "Export my data" and "Delete all my data" under Restore (SB-04); null hides each. */
    onExport: ((android.net.Uri) -> Unit)? = null,
    onDelete: (() -> Unit)? = null,
) {
    // Shiftbloom has its own, shorter paywall (docs/SHIFTBLOOM-TRUST.md SB-08); Burnout Guard's is below, unchanged.
    if (AppEdition.isNurse) {
        NursePaywallScreen(
            plans, productsState, isPurchasing, errorMessage, showDebugBypass, onPurchase, onReload, onRestore,
            onOpenTerms, onOpenPrivacy, onDebugBypass, onDismissError, onBack, nurseMap, today, onAfterHardShift, onExport, onDelete,
        )
        return
    }
    val nurse = AppEdition.isNurse
    val projection = if (nurse) nurseMap.planProjection() else null
    var selectedId by rememberSaveable { mutableStateOf(SubscriptionManager.YEARLY) }
    val yearly = plans.firstOrNull { it.basePlanId == SubscriptionManager.YEARLY }
    val monthly = plans.firstOrNull { it.basePlanId == SubscriptionManager.MONTHLY }
    val selected = if (selectedId == SubscriptionManager.YEARLY) yearly else monthly
    // Before plans load, assume the trial (it is what Play Console offers new subscribers).
    val trial = selected?.hasFreeTrial ?: plans.isEmpty()

    AppScreen(title = null, onBack = onBack) {
        // Shiftbloom: a heart with a heartbeat line; Burnout Guard keeps its shield.
        DecorativeIcon(if (nurse) R.drawable.ic_heart_pulse else R.drawable.ic_shield, Modifier.padding(top = 24.dp).size(44.dp))
        if (projection != null) {
            PersonalHeader(nurseMap, projection, today)
        } else {
            Text(
                stringResource(if (trial) R.string.paywall_title_trial else R.string.paywall_title),
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.semantics { heading() },
            )
        }

        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            // Shiftbloom leads with the plan (once there is one) and the shift sleep planner.
            if (projection != null) Benefit(R.drawable.ic_sparkle, R.string.paywall_benefit_plan)
            // Care points (docs/NURSE-PROGRESS.md §7): after the first line.
            if (nurse && projection != null) Benefit(R.drawable.ic_leaf, R.string.paywall_benefit_progress)
            if (nurse) Benefit(R.drawable.ic_moon, R.string.paywall_benefit_shift_sleep)
            if (nurse && projection == null) Benefit(R.drawable.ic_leaf, R.string.paywall_benefit_progress)
            // The nurse tools (docs/NURSE-TOOLS.md part 4).
            if (nurse) Benefit(R.drawable.ic_clock, R.string.paywall_benefit_pay)
            if (nurse) Benefit(R.drawable.ic_bell, R.string.paywall_benefit_credentials)
            Benefit(R.drawable.ic_today, R.string.paywall_benefit_checkin)
            Benefit(R.drawable.ic_trends, R.string.paywall_benefit_trends)
            Benefit(R.drawable.ic_sparkle, R.string.paywall_benefit_nudge)
            Benefit(R.drawable.ic_outlook, R.string.paywall_benefit_outlook)
            Benefit(R.drawable.ic_calendar, R.string.paywall_benefit_whatif)
            Benefit(R.drawable.ic_library, R.string.paywall_benefit_articles)
            Benefit(R.drawable.ic_lock, R.string.paywall_benefit_private)
        }

        PlanRow(
            title = stringResource(R.string.paywall_yearly),
            price = yearly?.formattedPrice ?: FALLBACK_YEARLY,
            period = stringResource(R.string.paywall_per_year),
            note = yearlyNote(plans, monthly, yearly),
            subNote = stringResource(R.string.paywall_per_month_billed_yearly, yearly?.perMonthPrice ?: FALLBACK_PER_MONTH),
            selected = selectedId == SubscriptionManager.YEARLY,
        ) { selectedId = SubscriptionManager.YEARLY }
        PlanRow(
            title = stringResource(R.string.paywall_monthly),
            price = monthly?.formattedPrice ?: FALLBACK_MONTHLY,
            period = stringResource(R.string.paywall_per_month),
            note = null,
            subNote = null,
            selected = selectedId == SubscriptionManager.MONTHLY,
        ) { selectedId = SubscriptionManager.MONTHLY }

        if (trial) {
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                TimelineLine(stringResource(R.string.paywall_timeline_today))
                TimelineLine(stringResource(R.string.paywall_timeline_day5))
                TimelineLine(stringResource(R.string.paywall_timeline_day7))
            }
        }

        // With the personal header, the trial or subscribe title sits just above the button.
        if (projection != null) {
            Text(
                stringResource(if (trial) R.string.paywall_title_trial else R.string.paywall_title),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth(),
            )
        }
        PrimaryButton(
            text = "",
            onClick = { if (selected != null) onPurchase(selected.basePlanId) else onReload() },
            enabled = !isPurchasing,
        ) {
            if (isPurchasing) {
                val busy = stringResource(R.string.paywall_purchasing)
                CircularProgressIndicator(
                    Modifier.size(22.dp).semantics { contentDescription = busy },
                    color = Burnout.colors.onAccent,
                    strokeWidth = 2.dp,
                )
            } else {
                Text(
                    stringResource(
                        when {
                            selected == null -> R.string.paywall_retry
                            trial -> R.string.paywall_start_trial
                            else -> R.string.paywall_subscribe
                        }
                    ),
                    style = MaterialTheme.typography.titleMedium,
                )
            }
        }

        val isYearly = selectedId == SubscriptionManager.YEARLY
        val price = selected?.formattedPrice ?: if (isYearly) FALLBACK_YEARLY else FALLBACK_MONTHLY
        val period = stringResource(if (isYearly) R.string.paywall_per_year else R.string.paywall_per_month)
        SecondaryText(
            if (trial) stringResource(R.string.paywall_terms_trial, price, period) else stringResource(R.string.paywall_terms),
            small = true,
        )

        FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            LinkButton(stringResource(R.string.paywall_restore), onRestore)
            LinkButton(stringResource(R.string.paywall_terms_link), onOpenTerms)
            LinkButton(stringResource(R.string.paywall_privacy_link), onOpenPrivacy)
        }

        // Shiftbloom: "After a hard shift" is free for everyone, so it is reachable without a plan.
        if (nurse && onAfterHardShift != null) {
            LinkButton(stringResource(R.string.paywall_hard_shift), onAfterHardShift)
        }

        if (showDebugBypass) {
            LinkButton(stringResource(R.string.paywall_debug_bypass), onDebugBypass)
        }

        WellnessDisclaimer()
    }

    if (errorMessage != null) {
        AlertDialog(
            onDismissRequest = onDismissError,
            title = { Text(stringResource(R.string.subscription_alert_title)) },
            text = { Text(errorMessage) },
            confirmButton = { TextButton(onClick = onDismissError) { Text(stringResource(R.string.ok)) } },
        )
    }
}

/**
 * The yearly row's note. Burnout Guard: "About two months free". Shiftbloom:
 * "Save {p}%" worked out from the store prices, or 28% before they load. The line
 * under it is "{yearly/12} a month, billed yearly" in both apps.
 */
@Composable
private fun yearlyNote(plans: List<Plan>, monthly: Plan?, yearly: Plan?): String? {
    if (!AppEdition.isNurse) return stringResource(R.string.paywall_two_months_free)
    val savings = when {
        monthly != null && yearly != null -> yearlySavingsPercent(monthly, yearly)
        plans.isEmpty() -> NURSE_FALLBACK_SAVINGS
        else -> null
    }
    // A yearly plan that costs as much as 12 months, or more, saves nothing worth a note.
    return savings?.takeIf { it > 0 }?.let { stringResource(R.string.paywall_save_percent_nurse, it) }
}

/**
 * "Your 12-week plan is ready": a small chart of the none and plan lines, where the plan
 * leads by the 12th week, and the plan's first three steps.
 */
@Composable
private fun PersonalHeader(record: NurseMapRecord, projection: NurseMapProjection, today: DayKey) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(
            stringResource(R.string.paywall_plan_ready),
            style = MaterialTheme.typography.headlineMedium,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        // docs/SHIFTBLOOM-GROWTH.md part 4: no user count until there is a real one.
        SecondaryText(stringResource(R.string.paywall_plan_ready_join))
    }
    val start = projection.startLevel
    val end = projection.plan.endLevel
    val date = today.adding(PLAN_DAYS).shortDate()
    val s0 = NurseMap.rounded(projection.startScore)
    val plan12 = NurseMap.rounded(projection.plan.endScore)
    // The plan projected (the saved one, else the snapshot's): its days when it has no work changes.
    val practiceDays = (record.plan ?: com.burnoutguard.core.NurseMapPlan.STANDARD).takeIf { it.workChanges.isEmpty() }?.daysPerWeek
    BgCard(spacing = 10) {
        ProjectionChart(
            projection,
            Modifier.fillMaxWidth(),
            lines = setOf(ProjectionScenarioId.NONE, ProjectionScenarioId.PLAN),
            bands = false,
            height = 140.dp,
            description = stringResource(R.string.paywall_plan_chart_cd, s0, plan12),
        )
        Text(
            if (end == start && plan12 >= s0) {
                stringResource(R.string.paywall_plan_summary_no_change, start.number)
            } else if (end == start && practiceDays != null) {
                // docs/SHIFTBLOOM-FIRST-WEEK.md D.14: the sentence names the practice days it assumes.
                pluralStringResource(R.plurals.paywall_plan_summary_practice, practiceDays, start.number, plan12, date, s0, practiceDays)
            } else if (end == start) {
                stringResource(R.string.paywall_plan_summary_same, start.number, plan12, date, s0)
            } else {
                stringResource(R.string.paywall_plan_summary, start.number, end.number, date)
            },
            style = MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
        )
    }
    val steps = record.latest?.let { NurseMap.plan(it.level).take(3) }.orEmpty()
    if (steps.isNotEmpty()) {
        SectionTitle(stringResource(R.string.map_plan_title))
        BgCard(spacing = 0) {
            steps.forEachIndexed { index, step ->
                if (index > 0) CardDivider()
                Row(Modifier.fillMaxWidth().padding(vertical = 10.dp).semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.Top) {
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
                    }
                }
            }
        }
    }
}

@Composable
private fun Benefit(icon: Int, text: Int) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        DecorativeIcon(icon, Modifier.size(22.dp))
        Spacer(Modifier.width(12.dp))
        Text(stringResource(text), style = MaterialTheme.typography.bodyLarge)
    }
}

@Composable
private fun TimelineLine(text: String) {
    Row(verticalAlignment = Alignment.Top) {
        Spacer(
            Modifier
                .padding(top = 7.dp)
                .size(8.dp)
                .background(Burnout.colors.accent, RoundedCornerShape(4.dp)),
        )
        Spacer(Modifier.width(10.dp))
        Text(text, style = MaterialTheme.typography.bodyMedium)
    }
}

@Composable
private fun PlanRow(
    title: String,
    price: String,
    period: String,
    note: String?,
    subNote: String?,
    selected: Boolean,
    onClick: () -> Unit,
) {
    val colors = Burnout.colors
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .background(colors.card, RoundedCornerShape(14.dp))
            .border(2.dp, if (selected) colors.accent else Color.Transparent, RoundedCornerShape(14.dp))
            .selectable(selected = selected, role = Role.RadioButton, onClick = onClick)
            .padding(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            if (note != null) {
                Text(note, color = colors.warm, style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.SemiBold)
            }
            if (subNote != null) SecondaryText(subNote, small = true)
        }
        Spacer(Modifier.width(12.dp))
        Column(horizontalAlignment = Alignment.End) {
            Text(price, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            SecondaryText(period, small = true)
        }
    }
}
