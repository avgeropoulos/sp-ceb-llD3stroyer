package com.burnoutguard.app

import android.app.Application
import android.content.Context
import com.burnoutguard.core.Edition

class BurnoutGuardApplication : Application() {
    lateinit var container: AppContainer
        private set

    /**
     * The earliest point in the process: Android calls this before any content
     * provider (androidx.startup, which starts WorkManager) and before [onCreate].
     */
    override fun attachBaseContext(base: Context) {
        Edition.current = BuildConfig.EDITION
        super.attachBaseContext(base)
    }

    override fun onCreate() {
        // First, before anything reads ContentLibrary: which app this is (Burnout Guard
        // or Nurse Burnout Guard) picks the built-in content, the update address and the
        // nudge wording. Activities, the widget receiver, the time-change receiver and
        // WorkManager workers all run in this process, after this point.
        Edition.current = BuildConfig.EDITION
        super.onCreate()
        container = AppContainer(this)
        // Before any UI: use the saved content download only if it still verifies.
        container.contentUpdater.loadSaved()
    }
}
