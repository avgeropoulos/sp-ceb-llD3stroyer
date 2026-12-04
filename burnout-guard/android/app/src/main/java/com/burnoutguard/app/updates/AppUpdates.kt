package com.burnoutguard.app.updates

import android.content.Context
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import com.burnoutguard.core.AppVersionInfo
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.ContentUpdate
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import com.google.android.play.core.ktx.isFlexibleUpdateAllowed
import com.google.android.play.core.ktx.isImmediateUpdateAllowed
import com.google.android.play.core.ktx.requestAppUpdateInfo
import java.lang.ref.WeakReference
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** What the update banner at the top of Today shows. */
sealed interface UpdateBanner {
    data object None : UpdateBanner

    /** Google Play has a flexible update; "Update" starts its download. */
    data object PlayAvailable : UpdateBanner

    /** The flexible update is downloading in the background. Nothing to press. */
    data object Downloading : UpdateBanner

    /** The flexible update is downloaded; "Restart" installs it. */
    data object ReadyToRestart : UpdateBanner

    /** Play said nothing (for example a sideloaded build), but the content file lists a newer version. */
    data class Store(val message: String, val storeUrl: String) : UpdateBanner

    /** Test builds only: a newer test build is published; "Update" downloads and installs it. */
    data class TestBuild(val info: TestBuildInfo) : UpdateBanner

    /** Test builds only: downloading the new test build. */
    data class TestBuildDownloading(val percent: Int) : UpdateBanner

    /** Test builds only: Android needs "Install unknown apps" allowed for Burnout Guard first. */
    data class TestBuildNeedsPermission(val info: TestBuildInfo) : UpdateBanner

    /** Test builds only: the download or install could not start; "Try again". */
    data class TestBuildFailed(val info: TestBuildInfo) : UpdateBanner
}

/** The decisions that do not need Google Play. Pure, so they can be unit-tested. */
object AppUpdatePolicy {
    /** The content file's fallback when Play offers nothing: a banner that opens [AppVersionInfo.storeUrl]. */
    fun fallback(installed: String, info: AppVersionInfo?, message: String): UpdateBanner {
        if (info == null) return UpdateBanner.None
        val url = info.storeUrl
        if (!url.startsWith("https://") && !url.startsWith("market://")) return UpdateBanner.None
        return if (ContentUpdate.isOlder(installed, info.latest)) UpdateBanner.Store(message, url) else UpdateBanner.None
    }

    /** True when the installed version is below the minimum the content file asks for. */
    fun isBelowMinimum(installed: String, info: AppVersionInfo?): Boolean =
        info != null && ContentUpdate.isOlder(installed, info.minimum)
}

/**
 * Google Play in-app updates. Flexible updates are offered with a banner;
 * an immediate (full-screen) update is started only when the installed
 * version is below the minimum in the content file. Every Play failure is
 * silent and falls back to the content file's version information.
 */
class AppUpdateController(
    context: Context,
    private val installedVersion: String,
    private val defaultMessage: String,
    /** Test builds only (null or disabled in store builds). */
    private val testBuilds: TestBuildUpdater? = null,
) {
    private val manager: AppUpdateManager by lazy { AppUpdateManagerFactory.create(context.applicationContext) }
    private var launcherRef: WeakReference<ActivityResultLauncher<IntentSenderRequest>>? = null
    private var listening = false

    /** The user dismissed the immediate flow in this process: don't push it again until the next start. */
    private var immediateDeclined = false
    private var latestInfo: AppUpdateInfo? = null

    private val _banner = MutableStateFlow<UpdateBanner>(UpdateBanner.None)
    val banner: StateFlow<UpdateBanner> = _banner.asStateFlow()

    private val listener = InstallStateUpdatedListener { state ->
        when (state.installStatus()) {
            InstallStatus.DOWNLOADED -> _banner.value = UpdateBanner.ReadyToRestart
            InstallStatus.PENDING, InstallStatus.DOWNLOADING -> _banner.value = UpdateBanner.Downloading
            InstallStatus.FAILED, InstallStatus.CANCELED -> _banner.value = UpdateBanner.PlayAvailable
            else -> Unit
        }
    }

    /** The activity's launcher for Play's update screens. Held weakly. */
    fun attach(launcher: ActivityResultLauncher<IntentSenderRequest>) {
        launcherRef = WeakReference(launcher)
    }

    /** Forgets [launcher] if it is still the attached one (a newer activity may have replaced it). */
    fun detach(launcher: ActivityResultLauncher<IntentSenderRequest>) {
        if (launcherRef?.get() === launcher) launcherRef = null
    }

    private var lastFlowWasImmediate = false

    /** Called with the result of Play's update screen. */
    fun onFlowResult(resultOk: Boolean) {
        if (!resultOk && lastFlowWasImmediate) immediateDeclined = true
    }

    /** Asks Google Play whether an update is available, and updates [banner]. Never throws. */
    suspend fun check() {
        // Test builds update themselves from GitHub; Google Play can't update them.
        if (testBuilds?.enabled == true) {
            val current = _banner.value
            if (current is UpdateBanner.TestBuildDownloading) return
            val newer = testBuilds.check()
            _banner.value = if (newer != null) UpdateBanner.TestBuild(newer) else UpdateBanner.None
            return
        }
        val minimumInfo = ContentLibrary.current.appVersions["android"]
        val info = try {
            if (!listening) {
                manager.registerListener(listener)
                listening = true
            }
            manager.requestAppUpdateInfo()
        } catch (_: Exception) {
            null
        }
        latestInfo = info
        if (info != null) {
            if (info.installStatus() == InstallStatus.DOWNLOADED) {
                _banner.value = UpdateBanner.ReadyToRestart
                return
            }
            if (info.installStatus() == InstallStatus.DOWNLOADING || info.installStatus() == InstallStatus.PENDING) {
                _banner.value = UpdateBanner.Downloading
                return
            }
            val belowMinimum = AppUpdatePolicy.isBelowMinimum(installedVersion, minimumInfo)
            val inProgress = info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS
            val available = info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
            if ((available || inProgress) && belowMinimum && info.isImmediateUpdateAllowed && !immediateDeclined) {
                if (startFlow(info, AppUpdateType.IMMEDIATE)) {
                    _banner.value = UpdateBanner.None
                    return
                }
            }
            if (available && info.isFlexibleUpdateAllowed) {
                _banner.value = UpdateBanner.PlayAvailable
                return
            }
        }
        // Play reported nothing we can use: fall back to the content file.
        val message = ContentLibrary.current.updateMessage.ifBlank { defaultMessage }
        _banner.value = AppUpdatePolicy.fallback(installedVersion, minimumInfo, message)
    }

    /** "Update" on a test-build banner: downloads the new build and opens Android's installer. */
    suspend fun startTestBuildUpdate(info: TestBuildInfo) {
        val updater = testBuilds ?: return
        _banner.value = UpdateBanner.TestBuildDownloading(0)
        val result = updater.downloadAndInstall(info) { percent -> _banner.value = UpdateBanner.TestBuildDownloading(percent) }
        _banner.value = when (result) {
            TestBuildUpdater.Result.InstallerOpened -> UpdateBanner.TestBuild(info)
            TestBuildUpdater.Result.NeedsPermission -> UpdateBanner.TestBuildNeedsPermission(info)
            TestBuildUpdater.Result.Failed -> UpdateBanner.TestBuildFailed(info)
        }
    }

    /** "Update" on a Play banner: starts the flexible download. */
    fun startFlexibleUpdate() {
        val info = latestInfo ?: return
        startFlow(info, AppUpdateType.FLEXIBLE)
    }

    /** "Restart": installs the downloaded update and restarts the app. */
    fun completeUpdate() {
        try {
            manager.completeUpdate()
        } catch (_: Exception) {
            // Silent; the banner stays so the user can try again.
        }
    }

    private fun startFlow(info: AppUpdateInfo, type: Int): Boolean {
        val launcher = launcherRef?.get() ?: return false
        return try {
            lastFlowWasImmediate = type == AppUpdateType.IMMEDIATE
            manager.startUpdateFlowForResult(info, launcher, AppUpdateOptions.newBuilder(type).build())
        } catch (_: Exception) {
            false
        }
    }
}

/** True for the banners about a newer TEST build (shown at the top of every screen). */
val UpdateBanner.isTestBuild: Boolean
    get() = this is UpdateBanner.TestBuild || this is UpdateBanner.TestBuildDownloading ||
        this is UpdateBanner.TestBuildNeedsPermission || this is UpdateBanner.TestBuildFailed

/** The banner for cards inside screens: test-build banners are shown at the top of the app instead. */
fun UpdateBanner.withoutTestBuild(): UpdateBanner = if (isTestBuild) UpdateBanner.None else this
