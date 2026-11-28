package com.burnoutguard.app

import android.app.Application

class BurnoutGuardApplication : Application() {
    lateinit var container: AppContainer
        private set

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
        // Before any UI: use the saved content download only if it still verifies.
        container.contentUpdater.loadSaved()
    }
}
