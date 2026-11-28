package com.burnoutguard.app

import com.burnoutguard.app.updates.AppUpdatePolicy
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.core.AppVersionInfo
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** The content file's fallback when Google Play reports nothing (for example a sideloaded build). */
class AppUpdatePolicyTest {
    private val store = "https://play.google.com/store/apps/details?id=com.burnoutguard.app"
    private val info = AppVersionInfo(latest = "1.2", minimum = "1.0", storeUrl = store)
    private val message = "A new version of Burnout Guard is available."

    @Test
    fun installedOlderThanLatestShowsTheStoreBanner() {
        assertEquals(UpdateBanner.Store(message, store), AppUpdatePolicy.fallback("1.1", info, message))
        assertEquals(UpdateBanner.Store(message, store), AppUpdatePolicy.fallback("1.0", info, message))
        // "1.10" is newer than "1.9", not older.
        assertEquals(UpdateBanner.Store(message, store), AppUpdatePolicy.fallback("1.9", info.copy(latest = "1.10"), message))
    }

    @Test
    fun installedEqualToLatestShowsNothing() {
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.2", info, message))
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.2.0", info, message))
    }

    @Test
    fun installedNewerThanLatestShowsNothing() {
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.3", info, message))
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.10", info.copy(latest = "1.9"), message))
    }

    @Test
    fun missingInfoOrUnsafeStoreLinkShowsNothing() {
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.0", null, message))
        assertEquals(UpdateBanner.None, AppUpdatePolicy.fallback("1.0", info.copy(storeUrl = "http://example.com"), message))
    }

    @Test
    fun belowMinimumAsksForAnImmediateUpdate() {
        assertTrue(AppUpdatePolicy.isBelowMinimum("0.9", info))
        assertFalse(AppUpdatePolicy.isBelowMinimum("1.0", info))
        assertFalse(AppUpdatePolicy.isBelowMinimum("1.1", info))
        assertFalse(AppUpdatePolicy.isBelowMinimum("0.9", null))
    }
}
