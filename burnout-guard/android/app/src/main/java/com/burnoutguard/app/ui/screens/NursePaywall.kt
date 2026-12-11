package com.burnoutguard.app.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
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
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.billing.Plan
import com.burnoutguard.app.billing.ProductsState
import com.burnoutguard.app.billing.SubscriptionManager
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.shortDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseMap
import com.burnoutguard.core.NurseMapProjection
import com.burnoutguard.core.NurseMapProjections
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.ProjectionScenarioId
import com.burnoutguard.core.ShiftbloomFree
import com.burnoutguard.core.TrialOffer

/*
 * Shiftbloom's paywall (docs/SHIFTBLOOM-TRUST.md SB-08, with SB-02, SB-03 and SB-04): the title,
 * the privacy promise, the plan's projection with the trials' range, both prices from Google Play
 * only (never a typed-in price), the trial's real dates, the terms under the buttons, Export and
 * Delete without a plan, four benefits and the always-free line.
 */

/** From this font scale up the prices come straight after the privacy line, so they show without scrolling. */
private const val LARGE_TEXT_PRICES_FIRST = 1.5f

/** A paywall date: "Dec 18", with the year when it is not this year's. */
fun paywallDate(day: DayKey, today: DayKey): String = if (day.year == today.year) day.shortDate() else day.mediumDate()

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun NursePaywallScreen(
    plans: List<Plan>,
    productsState: ProductsState,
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
    onBack: (() -> Unit)?,
    nurseMap: NurseMapRecord,
    today: DayKey,
    onAfterHardShift: (() -> Unit)?,
    onExport: ((Uri) -> Unit)?,
    onDelete: (() -> Unit)?,
) {
    val projection = nurseMap.planProjection()
    var selectedId by rememberSaveable { mutableStateOf(SubscriptionManager.YEARLY) }
    val yearly = plans.firstOrNull { it.basePlanId == SubscriptionManager.YEARLY }
    val monthly = plans.firstOrNull { it.basePlanId == SubscriptionManager.MONTHLY }
    val selected = if (selectedId == SubscriptionManager.YEARLY) yearly ?: monthly else monthly ?: yearly
    // The trial's end comes from the offer's free phase; without one, no trial wording at all.
    val trialEnd = selected?.takeIf { it.hasFreeTrial }?.let { TrialOffer.endDay(today, it.freeTrialPeriod) }
    val pricesShown = plans.isNotEmpty()
    val failed = !pricesShown && productsState == ProductsState.FAILED
    val pricesFirst = LocalDensity.current.fontScale >= LARGE_TEXT_PRICES_FIRST
    var confirmingDelete by rememberSaveable { mutableStateOf(false) }

    AppScreen(title = null, onBack = onBack) {
        DecorativeIcon(R.drawable.ic_heart_pulse, Modifier.padding(top = 24.dp).size(44.dp))
        Text(
            when {
                projection != null -> stringResource(R.string.paywall_plan_ready)
                trialEnd != null -> trialEnd.daysSince(today).let { pluralStringResource(R.plurals.paywall_title_trial_days_nurse, it, it) }
                else -> stringResource(R.string.paywall_title)
            },
            style = MaterialTheme.typography.headlineMedium,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        // SB-03: the privacy promise, word for word.
        Text(stringResource(R.string.privacy_promise_nurse), style = MaterialTheme.typography.bodyLarge)

        if (pricesFirst) Prices(yearly, monthly, selectedId, failed, onReload) { selectedId = it }
        if (projection != null) NursePersonalHeader(nurseMap, projection)
        if (!pricesFirst) Prices(yearly, monthly, selectedId, failed, onReload) { selectedId = it }

        if (trialEnd != null && selected != null) TrialTimeline(today, trialEnd, selected)

        PrimaryButton(
            text = "",
            onClick = { selected?.let { onPurchase(it.basePlanId) } },
            enabled = selected != null && !isPurchasing,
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
                    stringResource(if (trialEnd != null) R.string.paywall_start_trial_nurse else R.string.paywall_subscribe),
                    style = MaterialTheme.typography.titleMedium,
                )
            }
        }

        // The terms sit under the buttons, from the selected plan's own price.
        selected?.let { plan ->
            val period = stringResource(if (plan.basePlanId == SubscriptionManager.YEARLY) R.string.paywall_a_year_nurse else R.string.paywall_a_month_nurse)
            SecondaryText(
                if (trialEnd != null) {
                    stringResource(R.string.paywall_terms_trial_nurse, paywallDate(trialEnd, today), plan.formattedPrice, period)
                } else {
                    stringResource(R.string.paywall_terms_nurse, plan.formattedPrice, period)
                },
                small = true,
            )
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            LinkButton(stringResource(R.string.paywall_restore), onRestore)
            LinkButton(stringResource(R.string.paywall_terms_link), onOpenTerms)
            LinkButton(stringResource(R.string.paywall_privacy_link), onOpenPrivacy)
        }
        // SB-04: nobody is locked out of their own data.
        EscapeHatch(onExport, onDelete?.let { { confirmingDelete = true } })

        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            NurseBenefit(R.drawable.ic_moon, R.string.paywall_benefit_sleep_nurse)
            NurseBenefit(R.drawable.ic_clock, R.string.paywall_benefit_pickup_nurse)
            NurseBenefit(R.drawable.ic_bell, R.string.paywall_benefit_license_nurse)
            NurseBenefit(R.drawable.ic_sparkle, R.string.paywall_benefit_plan_nurse)
        }
        SecondaryText(ShiftbloomFree.ALWAYS_FREE_LINE)

        // "After a hard shift" is free for everyone, so it is reachable without a plan.
        if (onAfterHardShift != null) LinkButton(stringResource(R.string.paywall_hard_shift), onAfterHardShift)
        if (showDebugBypass) LinkButton(stringResource(R.string.paywall_debug_bypass), onDebugBypass)
        WellnessDisclaimer()
    }

    if (confirmingDelete && onDelete != null) {
        DeleteAllDialog(onConfirm = {
            confirmingDelete = false
            onDelete()
        }, onDismiss = { confirmingDelete = false })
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

/** The plan's projection: the score line, the trials' range, the chart with the plan's band and its caption. */
@Composable
private fun NursePersonalHeader(record: NurseMapRecord, projection: NurseMapProjection) {
    val latest = record.latest ?: return
    val s0 = NurseMap.rounded(projection.startScore)
    val plan12 = NurseMap.rounded(projection.plan.endScore)
    BgCard(spacing = 10) {
        ScoreStoryLines(latest, record.previousResult)
        ProjectionHeadline()
        ProjectionChart(
            projection,
            Modifier.fillMaxWidth(),
            lines = setOf(ProjectionScenarioId.NONE, ProjectionScenarioId.PLAN),
            bandLines = setOf(ProjectionScenarioId.PLAN),
            height = 140.dp,
            description = stringResource(R.string.paywall_plan_chart_cd, s0, plan12),
        )
        SecondaryText(planRangeCaptionText(projection), small = true)
        Text(practiceLineText(NurseMapProjections.activePlan(record.plan), projection.applied.size), style = MaterialTheme.typography.bodyMedium)
    }
}

/** Both prices with equal weight, from Google Play only; "Loading prices..." until then, or the error with Try again. */
@Composable
private fun Prices(yearly: Plan?, monthly: Plan?, selectedId: String, failed: Boolean, onReload: () -> Unit, onSelect: (String) -> Unit) {
    if (failed) {
        BgCard(spacing = 8) {
            Text(stringResource(R.string.paywall_prices_failed_nurse), style = MaterialTheme.typography.bodyLarge)
            PrimaryButton(stringResource(R.string.paywall_try_again_nurse), onReload)
        }
        return
    }
    val loading = stringResource(R.string.paywall_loading_prices_nurse)
    NursePlanRow(
        stringResource(R.string.paywall_yearly), yearly?.formattedPrice ?: loading, stringResource(R.string.paywall_per_year),
        yearly?.perMonthPrice?.let { stringResource(R.string.paywall_per_month_billed_yearly, it) },
        selected = yearly != null && selectedId == SubscriptionManager.YEARLY, enabled = yearly != null,
    ) { onSelect(SubscriptionManager.YEARLY) }
    NursePlanRow(
        stringResource(R.string.paywall_monthly), monthly?.formattedPrice ?: loading, stringResource(R.string.paywall_per_month),
        null, selected = monthly != null && selectedId == SubscriptionManager.MONTHLY, enabled = monthly != null,
    ) { onSelect(SubscriptionManager.MONTHLY) }
}

@Composable
private fun NursePlanRow(title: String, price: String, period: String, subNote: String?, selected: Boolean, enabled: Boolean, onClick: () -> Unit) {
    val colors = Burnout.colors
    Row(
        Modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .background(colors.card, RoundedCornerShape(14.dp))
            .border(2.dp, if (selected) colors.accent else Color.Transparent, RoundedCornerShape(14.dp))
            .selectable(selected = selected, enabled = enabled, role = Role.RadioButton, onClick = onClick)
            .padding(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            if (subNote != null) SecondaryText(subNote, small = true)
        }
        Spacer(Modifier.width(12.dp))
        Column(horizontalAlignment = Alignment.End) {
            Text(price, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            if (enabled) SecondaryText(period, small = true)
        }
    }
}

/** Today, the reminder day (2 days before the end) and the end, from the offer's own period. */
@Composable
private fun TrialTimeline(today: DayKey, end: DayKey, plan: Plan) {
    val period = stringResource(if (plan.basePlanId == SubscriptionManager.YEARLY) R.string.paywall_a_year_nurse else R.string.paywall_a_month_nurse)
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        TimelineDot(stringResource(R.string.paywall_timeline_today))
        TimelineDot(stringResource(R.string.paywall_timeline_day5_nurse, paywallDate(TrialOffer.reminderDay(today, end), today)))
        TimelineDot(stringResource(R.string.paywall_timeline_end_nurse, paywallDate(end, today), plan.formattedPrice, period))
    }
}

@Composable
private fun TimelineDot(text: String) {
    Row(verticalAlignment = Alignment.Top) {
        Spacer(Modifier.padding(top = 7.dp).size(8.dp).background(Burnout.colors.accent, RoundedCornerShape(4.dp)))
        Spacer(Modifier.width(10.dp))
        Text(text, style = MaterialTheme.typography.bodyMedium)
    }
}

@Composable
private fun NurseBenefit(icon: Int, text: Int) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        DecorativeIcon(icon, Modifier.size(22.dp))
        Spacer(Modifier.width(12.dp))
        Text(stringResource(text), style = MaterialTheme.typography.bodyLarge)
    }
}

/** SB-04: "Export my data" and "Delete all my data", working with no subscription. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun EscapeHatch(onExport: ((Uri) -> Unit)?, onDelete: (() -> Unit)?) {
    val exporter = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null) onExport?.invoke(uri)
    }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        if (onExport != null) LinkButton(stringResource(R.string.paywall_export_nurse), { exporter.launch(exportFileName()) })
        if (onDelete != null) LinkButton(stringResource(R.string.paywall_delete_nurse), onDelete, color = MaterialTheme.colorScheme.error)
    }
}

/** The delete confirmation, as in Settings. */
@Composable
internal fun DeleteAllDialog(onConfirm: () -> Unit, onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        text = { Text(stringResource(R.string.settings_delete_confirm)) },
        confirmButton = {
            TextButton(onClick = onConfirm) { Text(stringResource(R.string.settings_delete), color = MaterialTheme.colorScheme.error) }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text(stringResource(R.string.cancel)) } },
    )
}
