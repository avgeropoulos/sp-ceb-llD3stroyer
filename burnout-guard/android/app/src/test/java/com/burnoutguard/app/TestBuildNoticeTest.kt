package com.burnoutguard.app

import android.Manifest
import android.app.Application
import android.app.NotificationManager
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.reminders.Notifications
import com.burnoutguard.app.updates.TestBuildInfo
import com.burnoutguard.app.updates.TestBuildNotices
import com.burnoutguard.app.updates.UpdateBanner
import com.burnoutguard.app.updates.isTestBuild
import com.burnoutguard.app.updates.withoutTestBuild
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

@RunWith(AndroidJUnit4::class)
class TestBuildNoticeTest {
    private val app: Application = ApplicationProvider.getApplicationContext()
    private val info = TestBuildInfo(13, "1.0", "https://example.com/a.apk", "0".repeat(64), "")

    @Test
    fun eachBuildIsAnnouncedOnce() {
        assertTrue(TestBuildNotices.shouldNotify(app, 13))
        TestBuildNotices.markNotified(app, 13)
        assertFalse(TestBuildNotices.shouldNotify(app, 13))
        assertFalse(TestBuildNotices.shouldNotify(app, 12))
        assertTrue(TestBuildNotices.shouldNotify(app, 14))
    }

    @Test
    fun testBuildBannersMoveToTheTopOfTheApp() {
        listOf(
            UpdateBanner.TestBuild(info),
            UpdateBanner.TestBuildDownloading(40),
            UpdateBanner.TestBuildNeedsPermission(info),
            UpdateBanner.TestBuildFailed(info),
        ).forEach {
            assertTrue(it.isTestBuild)
            assertEquals(UpdateBanner.None, it.withoutTestBuild())
        }
        assertFalse(UpdateBanner.PlayAvailable.isTestBuild)
        assertEquals(UpdateBanner.PlayAvailable, UpdateBanner.PlayAvailable.withoutTestBuild())
        assertEquals(UpdateBanner.ReadyToRestart, UpdateBanner.ReadyToRestart.withoutTestBuild())
    }

    @Test
    fun notificationOpensTheAppToStartTheUpdate() {
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertTrue(Notifications.postTestBuild(app, 13))
        val manager = app.getSystemService(NotificationManager::class.java)
        val posted = shadowOf(manager).allNotifications.single()
        assertEquals("Test build 13 is ready to install.", shadowOf(posted).contentTitle)
        val intent = shadowOf(posted.contentIntent).savedIntent
        assertEquals(Notifications.OPEN_TEST_UPDATE, intent.getStringExtra(Notifications.EXTRA_OPEN))
        // Not a screen route: MainActivity starts the download instead of navigating.
        assertEquals(null, MainActivity.routeFor(Notifications.OPEN_TEST_UPDATE))
    }

    @Test
    fun noNotificationWithoutPermission() {
        shadowOf(app).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(Notifications.postTestBuild(app, 13))
    }
}
