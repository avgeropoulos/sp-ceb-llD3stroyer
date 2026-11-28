package com.burnoutguard.app.ui.components

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.updates.UpdateBanner

/** A calm card about a new app version. Shows nothing for [UpdateBanner.None]. */
@Composable
fun UpdateBannerCard(banner: UpdateBanner, onUpdate: (UpdateBanner) -> Unit, onRestart: () -> Unit, modifier: Modifier = Modifier) {
    val (message, action) = when (banner) {
        UpdateBanner.None -> return
        UpdateBanner.PlayAvailable -> stringResource(R.string.update_available) to stringResource(R.string.update_button)
        is UpdateBanner.Store -> banner.message to stringResource(R.string.update_button)
        UpdateBanner.Downloading -> stringResource(R.string.update_downloading) to null
        UpdateBanner.ReadyToRestart -> stringResource(R.string.update_ready) to stringResource(R.string.update_restart)
        is UpdateBanner.TestBuild -> stringResource(R.string.test_update_available, banner.info.versionCode) to stringResource(R.string.update_button)
        is UpdateBanner.TestBuildDownloading -> stringResource(R.string.test_update_downloading, banner.percent) to null
        is UpdateBanner.TestBuildNeedsPermission -> stringResource(R.string.test_update_permission) to stringResource(R.string.update_button)
        is UpdateBanner.TestBuildFailed -> stringResource(R.string.test_update_failed) to stringResource(R.string.test_update_retry)
    }
    BgCard(modifier = modifier, spacing = 4) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(message, modifier = Modifier.weight(1f).padding(end = 8.dp), style = MaterialTheme.typography.bodyMedium)
            if (action != null) {
                LinkButton(action, {
                    if (banner == UpdateBanner.ReadyToRestart) onRestart() else onUpdate(banner)
                })
            }
        }
    }
}
