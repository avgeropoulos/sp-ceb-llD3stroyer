package com.burnoutguard.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.lifecycleScope
import com.burnoutguard.app.content.ContentUpdateWorker
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.ui.BurnoutGuardApp
import com.burnoutguard.app.ui.Routes
import com.burnoutguard.app.ui.theme.BurnoutGuardTheme
import com.burnoutguard.app.updates.TestBuildCheckWorker
import com.burnoutguard.app.updates.UpdateBanner
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private val container: AppContainer get() = (application as BurnoutGuardApplication).container
    private val viewModel: AppViewModel by viewModels { AppViewModel.factory(container) }

    /** A screen a notification or the widget asked to open (the weekly recap opens Trends, the widget the check-in). */
    private val openRequests = MutableStateFlow<String?>(null)

    /** Google Play's update screens report back here. */
    private val updateLauncher = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { result ->
        container.appUpdates.onFlowResult(result.resultCode == RESULT_OK)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        handleIntent(intent)

        val subscriptions = container.subscriptionManager
        subscriptions.start()
        Notifications.ensureChannel(this)
        viewModel.syncReminders()

        val content = container.contentUpdater
        val appUpdates = container.appUpdates
        appUpdates.attach(updateLauncher)
        try {
            ContentUpdateWorker.schedule(this)
            // Shiftbloom: the daily reminder resync (nothing in Burnout Guard).
            com.burnoutguard.app.reminders.ReminderResyncWorker.schedule(this)
            if (container.testBuildUpdater.enabled) TestBuildCheckWorker.schedule(this)
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }
        container.ensureWidgetMidnightRefresh()

        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onResume(owner: LifecycleOwner) {
                viewModel.refreshForNewDay()
                lifecycleScope.launch { subscriptions.refreshEntitlement() }
                // At most once a day; does nothing if the last check was under 24 hours ago.
                container.applicationScope.launch { content.checkIfDue() }
                lifecycleScope.launch { appUpdates.check() }
            }
        })

        setContent {
            val contentVersion by content.contentVersion.collectAsStateWithLifecycle()
            BurnoutGuardTheme {
                // New content: rebuild every screen so they re-read articles, evidence, story and links.
                key(contentVersion) {
                    BurnoutGuardApp(
                        viewModel = viewModel,
                        subscriptions = subscriptions,
                        contentUpdater = content,
                        appUpdates = appUpdates,
                        openRequests = openRequests,
                        onOpenHandled = { openRequests.value = null },
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        container.appUpdates.detach(updateLauncher)
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent?.getStringExtra(Notifications.EXTRA_OPEN) == Notifications.OPEN_TEST_UPDATE) {
            intent.removeExtra(Notifications.EXTRA_OPEN)
            startTestBuildUpdate()
            return
        }
        val route = routeFor(intent?.getStringExtra(Notifications.EXTRA_OPEN)) ?: return
        openRequests.value = route
        intent?.removeExtra(Notifications.EXTRA_OPEN)
    }

    /** The test-build notification was tapped: look again and, if a newer build is there, start downloading it. */
    private fun startTestBuildUpdate() {
        val appUpdates = container.appUpdates
        lifecycleScope.launch {
            appUpdates.check()
            val banner = appUpdates.banner.value
            if (banner is UpdateBanner.TestBuild) appUpdates.startTestBuildUpdate(banner.info)
        }
    }

    companion object {
        /** The screen an EXTRA_OPEN value asks for: the weekly recap opens Trends, the widget the check-in. */
        fun routeFor(open: String?): String? = when (open) {
            Notifications.OPEN_TRENDS -> Routes.TRENDS
            Notifications.OPEN_CHECK_IN -> Routes.CHECK_IN
            // Shiftbloom's evening reminder.
            Notifications.OPEN_GOOD_THINGS -> if (AppEdition.isNurse) Routes.GOOD_THINGS else null
            // Shiftbloom's Next shift widget.
            Notifications.OPEN_SLEEP -> if (AppEdition.isNurse) Routes.SLEEP else null
            // Shiftbloom's licence and certification reminders.
            Notifications.OPEN_LEARN -> if (AppEdition.isNurse) Routes.LEARN else null
            else -> null
        }
    }
}
