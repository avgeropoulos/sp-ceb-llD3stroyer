package com.burnoutguard.app

import android.app.Application
import android.content.Intent
import android.provider.Settings
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.updates.AppUpdateController
import com.burnoutguard.app.updates.TestBuildInfo
import com.burnoutguard.app.updates.TestBuildPolicy
import com.burnoutguard.app.updates.TestBuildTransport
import com.burnoutguard.app.updates.TestBuildUpdater
import com.burnoutguard.app.updates.UpdateBanner
import java.io.File
import java.security.MessageDigest
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Shadows.shadowOf

@RunWith(AndroidJUnit4::class)
class TestBuildUpdaterTest {
    private val app: Application = ApplicationProvider.getApplicationContext()
    private val apkBytes = "pretend apk".toByteArray()
    private val apkSha = MessageDigest.getInstance("SHA-256").digest(apkBytes).joinToString("") { "%02x".format(it) }

    private fun json(code: Int, sha: String = apkSha, url: String = "https://example.com/a.apk") =
        """{"versionCode":$code,"versionName":"1.0","apkUrl":"$url","sha256":"$sha","notes":"x"}"""

    private class FakeTransport(var json: String?, var bytes: ByteArray?) : TestBuildTransport {
        var downloads = 0
        override suspend fun text(url: String) = json
        override suspend fun download(url: String, target: File, onProgress: (Int) -> Unit): Boolean {
            downloads++
            val b = bytes ?: return false
            target.parentFile?.mkdirs()
            target.writeBytes(b)
            onProgress(100)
            return true
        }
    }

    private fun updater(t: TestBuildTransport, url: String = "https://example.com/update.json", installed: Int = 5) =
        TestBuildUpdater(app, url, installed, t)

    @Test
    fun parsesAndRejectsBadMetadata() {
        assertEquals(7, TestBuildPolicy.parse(json(7))!!.versionCode)
        assertNull(TestBuildPolicy.parse(json(7, url = "http://example.com/a.apk")))
        assertNull(TestBuildPolicy.parse(json(7, sha = "abc")))
        assertNull(TestBuildPolicy.parse("not json"))
        assertTrue(TestBuildPolicy.isNewer(TestBuildPolicy.parse(json(6)), 5))
        assertFalse(TestBuildPolicy.isNewer(TestBuildPolicy.parse(json(5)), 5))
        assertFalse(TestBuildPolicy.isNewer(null, 5))
    }

    @Test
    fun checkFindsOnlyNewerBuildsAndIsOffInStoreBuilds() = runBlocking {
        assertNotNull(updater(FakeTransport(json(6), apkBytes)).check())
        assertNull(updater(FakeTransport(json(5), apkBytes)).check())
        assertNull(updater(FakeTransport(null, apkBytes)).check())
        val store = updater(FakeTransport(json(99), apkBytes), url = "")
        assertFalse(store.enabled)
        assertNull(store.check())
    }

    @Test
    fun asksForInstallPermissionFirst() = runBlocking {
        shadowOf(app.packageManager).setCanRequestPackageInstalls(false)
        val t = FakeTransport(json(6), apkBytes)
        val result = updater(t).downloadAndInstall(TestBuildPolicy.parse(json(6))!!) {}
        assertEquals(TestBuildUpdater.Result.NeedsPermission, result)
        assertEquals(0, t.downloads)
        assertEquals(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, shadowOf(app).nextStartedActivity.action)
    }

    @Test
    fun rejectsADownloadWithTheWrongChecksum() = runBlocking {
        shadowOf(app.packageManager).setCanRequestPackageInstalls(true)
        val t = FakeTransport(json(6), "tampered".toByteArray())
        val result = updater(t).downloadAndInstall(TestBuildPolicy.parse(json(6))!!) {}
        assertEquals(TestBuildUpdater.Result.Failed, result)
        assertFalse(File(app.cacheDir, "test-updates/update.apk").exists())
        assertNull(shadowOf(app).nextStartedActivity)
    }

    @Test
    fun opensTheInstallerForAVerifiedDownloadAndReusesIt() = runBlocking {
        shadowOf(app.packageManager).setCanRequestPackageInstalls(true)
        val t = FakeTransport(json(6), apkBytes)
        val info: TestBuildInfo = TestBuildPolicy.parse(json(6))!!
        assertEquals(TestBuildUpdater.Result.InstallerOpened, updater(t).downloadAndInstall(info) {})
        val intent = shadowOf(app).nextStartedActivity
        assertEquals(Intent.ACTION_VIEW, intent.action)
        assertEquals("application/vnd.android.package-archive", intent.type)
        assertTrue(intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
        // Tapping Update again does not download a second time.
        updater(t).downloadAndInstall(info) {}
        assertEquals(1, t.downloads)
    }

    @Test
    fun bannerOffersTheTestBuildInsteadOfGooglePlay() = runBlocking {
        val controller = AppUpdateController(app, "1.0", "msg", testBuilds = updater(FakeTransport(json(6), apkBytes)))
        controller.check()
        assertTrue(controller.banner.value is UpdateBanner.TestBuild)
        val upToDate = AppUpdateController(app, "1.0", "msg", testBuilds = updater(FakeTransport(json(5), apkBytes)))
        upToDate.check()
        assertEquals(UpdateBanner.None, upToDate.banner.value)
    }

    @Test
    fun debugBuildsPointAtTheGitHubTestChannel() {
        assertTrue(BuildConfig.TEST_UPDATES_URL.startsWith("https://github.com/"))
        assertTrue(BuildConfig.TEST_UPDATES_URL.endsWith("/update.json"))
    }
}
