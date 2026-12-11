package com.burnoutguard.app.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.res.stringResource
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.NavRow
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.core.AccessState
import com.burnoutguard.core.FreeFeature
import com.burnoutguard.core.ShiftbloomFree

/*
 * "Your Shiftbloom" (docs/SHIFTBLOOM-TRUST.md SB-04): the home for anyone without a plan right
 * now, instead of a bare paywall. Everything on the always-free list is a row here, each opening
 * its own screen (read-only where the list says so), plus 988 and "See plans".
 */

/** True when the app opens Your Shiftbloom: no access now, and the first check-in is done. */
fun showsYourShiftbloom(state: AccessState, hasCheckIns: Boolean): Boolean = !state.hasAccess && hasCheckIns

/** The status line under the title for [state]. */
fun yourStatusLine(state: AccessState): Int = when (state) {
    AccessState.TRIAL_ENDED -> R.string.your_status_trial_ended_nurse
    AccessState.LAPSED -> R.string.your_status_lapsed_nurse
    AccessState.OFFLINE -> R.string.your_status_offline_nurse
    AccessState.NEVER_SUBSCRIBED, AccessState.ACTIVE, AccessState.TRIAL -> R.string.your_status_never_nurse
}

/** The home's rows, in the always-free list's order (export and delete are two rows). */
private fun rowsOf(feature: FreeFeature): List<Int> = when (feature) {
    FreeFeature.CHECK_IN -> listOf(R.string.your_row_check_in_nurse)
    FreeFeature.HARD_SHIFT -> listOf(R.string.your_row_hard_shift_nurse)
    FreeFeature.GOOD_THINGS -> listOf(R.string.your_row_good_things_nurse)
    FreeFeature.ROSTER -> listOf(R.string.your_row_shifts_nurse)
    FreeFeature.LICENSES -> listOf(R.string.your_row_licenses_nurse)
    FreeFeature.HISTORY -> listOf(R.string.your_row_history_nurse)
    FreeFeature.SETTINGS -> listOf(R.string.your_row_settings_nurse)
    FreeFeature.EXPORT_DELETE -> listOf(R.string.your_row_export_nurse, R.string.your_row_delete_nurse)
}

@Composable
fun YourShiftbloomScreen(
    state: AccessState,
    onCheckIn: () -> Unit,
    onHardShift: () -> Unit,
    onGoodThings: () -> Unit,
    onShifts: () -> Unit,
    onLicenses: () -> Unit,
    onHistory: () -> Unit,
    onSettings: () -> Unit,
    onExport: (Uri) -> Unit,
    onDelete: () -> Unit,
    onSeePlans: () -> Unit,
    onRetry: () -> Unit,
) {
    var confirmingDelete by rememberSaveable { mutableStateOf(false) }
    val exporter = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { uri ->
        if (uri != null) onExport(uri)
    }
    val actions = mapOf(
        R.string.your_row_check_in_nurse to onCheckIn,
        R.string.your_row_hard_shift_nurse to onHardShift,
        R.string.your_row_good_things_nurse to onGoodThings,
        R.string.your_row_shifts_nurse to onShifts,
        R.string.your_row_licenses_nurse to onLicenses,
        R.string.your_row_history_nurse to onHistory,
        R.string.your_row_settings_nurse to onSettings,
        R.string.your_row_export_nurse to { exporter.launch(exportFileName()) },
        R.string.your_row_delete_nurse to { confirmingDelete = true },
    )
    AppScreen(title = stringResource(R.string.your_title_nurse)) {
        Text(stringResource(yourStatusLine(state)), style = MaterialTheme.typography.bodyLarge)
        if (state == AccessState.OFFLINE) PrimaryButton(stringResource(R.string.your_try_again_nurse), onRetry)
        SectionTitle(stringResource(R.string.your_still_free_nurse))
        BgCard(spacing = 0) {
            ShiftbloomFree.features.flatMap(::rowsOf).forEachIndexed { i, label ->
                if (i > 0) CardDivider()
                NavRow(
                    stringResource(label),
                    actions.getValue(label),
                    color = if (label == R.string.your_row_delete_nurse) MaterialTheme.colorScheme.error else androidx.compose.ui.graphics.Color.Unspecified,
                )
            }
        }
        // 988 and the crisis line, as on the map's level 4 card.
        CrisisCard()
        PrimaryButton(stringResource(R.string.see_plans_nurse), onSeePlans)
        SecondaryText(ShiftbloomFree.ALWAYS_FREE_LINE, small = true)
        WellnessDisclaimer()
    }
    if (confirmingDelete) {
        DeleteAllDialog(onConfirm = {
            confirmingDelete = false
            onDelete()
        }, onDismiss = { confirmingDelete = false })
    }
}

/** A paid screen reached from Your Shiftbloom: one "See plans" row, never several locks (SB-04). */
@Composable
fun SeePlansScreen(title: String, onSeePlans: () -> Unit, onBack: () -> Unit) {
    AppScreen(title = title, onBack = onBack) {
        BgCard(spacing = 8) {
            SecondaryText(stringResource(R.string.read_only_line_nurse))
            PrimaryButton(stringResource(R.string.see_plans_nurse), onSeePlans)
        }
    }
}
