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
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private val container: AppContainer get() = (application as BurnoutGuardApplication).container
    private val viewModel: AppViewModel by viewModels { AppViewModel.factory(container) }

    /** A screen a notification asked to open (the weekly recap opens Trends). */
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
        } catch (_: IllegalStateException) {
            // WorkManager isn't available (only in some test setups).
        }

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
        if (intent?.getStringExtra(Notifications.EXTRA_OPEN) == Notifications.OPEN_TRENDS) {
            openRequests.value = Routes.TRENDS
            intent.removeExtra(Notifications.EXTRA_OPEN)
        }
    }
}
