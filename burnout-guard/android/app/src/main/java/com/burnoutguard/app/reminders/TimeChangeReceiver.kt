package com.burnoutguard.app.reminders

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.work.ExistingWorkPolicy
import com.burnoutguard.app.BurnoutGuardApplication
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * The clock or time zone changed (travel, manual change). Recalculates the
 * repeating reminders so they stay at the chosen local time.
 */
class TimeChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_TIMEZONE_CHANGED && intent.action != Intent.ACTION_TIME_CHANGED) return
        val container = (context.applicationContext as? BurnoutGuardApplication)?.container ?: return
        val pending = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                container.reminderScheduler.sync(container.settingsRepository.current(), ExistingWorkPolicy.REPLACE)
                // Nurse Burnout Guard's evening reminder and per-shift reminders (nothing in Burnout Guard).
                container.syncNurseReminders(ExistingWorkPolicy.REPLACE)
                // The widget's "today" may have changed, and its midnight redraw moves with the clock.
                container.refreshWidget()
                container.ensureWidgetMidnightRefresh(ExistingWorkPolicy.REPLACE)
            } finally {
                pending.finish()
            }
        }
    }
}
