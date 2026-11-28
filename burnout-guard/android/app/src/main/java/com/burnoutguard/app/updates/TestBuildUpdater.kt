package com.burnoutguard.app.updates

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject

/*
 * Self-updating for TEST builds only (the debug build you install from GitHub).
 *
 * Each push builds a new test APK and publishes it with a small update.json to
 * the GitHub release "burnout-guard-android-test". The app reads update.json,
 * and if the build number is higher than its own, downloads the APK, checks its
 * SHA-256, and hands it to Android's installer. Android only accepts it if it
 * is signed with the same key as the installed app (the test key in
 * app/test-builds.keystore), so check-ins and settings are kept.
 *
 * Store builds never do this: their TEST_UPDATES_URL is empty, and the install
 * permission and file provider exist only in the debug manifest. Google Play
 * apps must update through Google Play (AppUpdateController).
 */

/** One published test build, as described by update.json. */
data class TestBuildInfo(
    val versionCode: Int,
    val versionName: String,
    val apkUrl: String,
    val sha256: String,
    val notes: String,
)

/** Pure decisions, so they can be unit-tested. */
object TestBuildPolicy {
    fun parse(json: String): TestBuildInfo? = try {
        val o = JSONObject(json)
        val info = TestBuildInfo(
            versionCode = o.getInt("versionCode"),
            versionName = o.optString("versionName", ""),
            apkUrl = o.getString("apkUrl"),
            sha256 = o.getString("sha256").lowercase(),
            notes = o.optString("notes", ""),
        )
        if (info.apkUrl.startsWith("https://") && info.sha256.matches(Regex("[0-9a-f]{64}"))) info else null
    } catch (_: Exception) {
        null
    }

    fun isNewer(info: TestBuildInfo?, installedVersionCode: Int): Boolean =
        info != null && info.versionCode > installedVersionCode

    fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                digest.update(buffer, 0, n)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}

/** Fetches update.json and the APK. Replaceable in tests. */
interface TestBuildTransport {
    /** The text at [url], or null on any failure. */
    suspend fun text(url: String): String?

    /** Saves [url] to [target], reporting progress 0..100. False on any failure. */
    suspend fun download(url: String, target: File, onProgress: (Int) -> Unit): Boolean
}

object HttpsTestBuildTransport : TestBuildTransport {
    private fun open(url: String): HttpURLConnection {
        val c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 15_000
        c.readTimeout = 30_000
        c.useCaches = false
        c.instanceFollowRedirects = true // GitHub release downloads redirect to its file host
        return c
    }

    override suspend fun text(url: String): String? = withContext(Dispatchers.IO) {
        try {
            val c = open(url)
            try {
                if (c.responseCode != 200) null else c.inputStream.use { it.readBytes().toString(Charsets.UTF_8) }
            } finally {
                c.disconnect()
            }
        } catch (_: IOException) {
            null
        }
    }

    override suspend fun download(url: String, target: File, onProgress: (Int) -> Unit): Boolean = withContext(Dispatchers.IO) {
        try {
            val c = open(url)
            try {
                if (c.responseCode != 200) return@withContext false
                val total = c.contentLengthLong
                target.parentFile?.mkdirs()
                val partial = File(target.path + ".part")
                c.inputStream.use { input ->
                    partial.outputStream().use { output ->
                        val buffer = ByteArray(64 * 1024)
                        var done = 0L
                        var lastPercent = -1
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            output.write(buffer, 0, n)
                            done += n
                            if (total > 0) {
                                val p = (done * 100 / total).toInt()
                                if (p != lastPercent) {
                                    lastPercent = p
                                    onProgress(p)
                                }
                            }
                        }
                    }
                }
                partial.renameTo(target)
            } finally {
                c.disconnect()
            }
        } catch (_: IOException) {
            false
        }
    }
}

class TestBuildUpdater(
    private val context: Context,
    private val updateUrl: String,
    private val installedVersionCode: Int,
    private val transport: TestBuildTransport = HttpsTestBuildTransport,
) {
    val enabled: Boolean get() = updateUrl.isNotBlank()

    private val apkFile: File get() = File(context.cacheDir, "test-updates/update.apk")

    /** The newer test build, or null if there is none or the check failed. */
    suspend fun check(): TestBuildInfo? {
        if (!enabled) return null
        val info = transport.text(updateUrl)?.let(TestBuildPolicy::parse)
        if (!TestBuildPolicy.isNewer(info, installedVersionCode)) {
            apkFile.delete() // an old download is no longer needed
            return null
        }
        return info
    }

    sealed interface Result {
        data object InstallerOpened : Result
        data object NeedsPermission : Result
        data object Failed : Result
    }

    /** Downloads [info]'s APK (reusing a verified earlier download) and opens Android's installer. */
    suspend fun downloadAndInstall(info: TestBuildInfo, onProgress: (Int) -> Unit): Result {
        if (!context.packageManager.canRequestPackageInstalls()) {
            openInstallPermissionSettings()
            return Result.NeedsPermission
        }
        val file = apkFile
        val alreadyHave = file.exists() && withContext(Dispatchers.IO) { TestBuildPolicy.sha256(file) } == info.sha256
        if (!alreadyHave) {
            file.delete()
            if (!transport.download(info.apkUrl, file, onProgress)) return Result.Failed
            val actual = withContext(Dispatchers.IO) { TestBuildPolicy.sha256(file) }
            if (actual != info.sha256) {
                file.delete()
                return Result.Failed
            }
        }
        return try {
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.testupdates", file)
            context.startActivity(
                Intent(Intent.ACTION_VIEW)
                    .setDataAndType(uri, "application/vnd.android.package-archive")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            Result.InstallerOpened
        } catch (_: Exception) {
            Result.Failed
        }
    }

    private fun openInstallPermissionSettings() {
        try {
            context.startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (_: ActivityNotFoundException) {
            // Very old or unusual phones: the user can still allow it in Settings.
        }
    }
}
