package com.burnoutguard.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.lifecycleScope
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

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        handleIntent(intent)

        val subscriptions = container.subscriptionManager
        subscriptions.start()
        Notifications.ensureChannel(this)
        viewModel.syncReminders()

        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onResume(owner: LifecycleOwner) {
                viewModel.refreshForNewDay()
                lifecycleScope.launch { subscriptions.refreshEntitlement() }
            }
        })

        setContent {
            BurnoutGuardTheme {
                BurnoutGuardApp(
                    viewModel = viewModel,
                    subscriptions = subscriptions,
                    openRequests = openRequests,
                    onOpenHandled = { openRequests.value = null },
                )
            }
        }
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
