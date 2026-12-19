package com.iliad

import android.annotation.TargetApi
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageInfo
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.lang.ref.WeakReference
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * One-tap app updates. CI publishes `iliad-update.json` next to `Iliad.apk` (Iliad Heroes:
 * `iliad-heroes-update.json` next to `IliadHeroes.apk`) in the GitHub release this build came
 * from. [check] compares its version code with ours; when the player taps Update, [install]
 * downloads the APK, checks its size and SHA-256, and hands it to Android's package installer,
 * where the player confirms. Every build is signed with the same key, so the new version installs
 * over this one and keeps the saved game.
 *
 * State changes are reported to the page through [report] as JSON (see [stateJson]).
 * Network work runs on its own thread; [install]'s installer launch runs on the UI thread.
 *
 * MainActivity makes a new updater in every onCreate, but a job's thread can outlive its Activity.
 * So only one job runs per process (see [busy]), and a job started by an older updater hands its
 * state and the installer launch to the newest one ([current]).
 */
class AppUpdater(private val activity: Activity, private val report: (String) -> Unit) {
    private val manifestUrl: String? = run {
        val id = activity.resources.getIdentifier("update_manifest_url", "string", activity.packageName)
        val url = if (id != 0) activity.getString(id) else ""
        if (HostLogic.isTrustedDownload(url)) url else null
    }

    /** False when the build has no manifest URL (local, pull-request and play builds): no network, ever. */
    val enabled: Boolean get() = manifestUrl != null

    /** Version code of the running app. */
    val installedCode: Long = try {
        versionCodeOf(activity.packageManager.getPackageInfo(activity.packageName, 0))
    } catch (e: Throwable) {
        Log.w(TAG, e)
        0L
    }

    /** Version name of the running app, e.g. "1.499". */
    val installedName: String = try {
        activity.packageManager.getPackageInfo(activity.packageName, 0).versionName ?: ""
    } catch (e: Throwable) {
        ""
    }

    /** When the last check finished (elapsed realtime), to look again after a long time away. */
    @Volatile private var checkedAt = 0L

    @Volatile private var state = if (manifestUrl != null) STATE_IDLE else STATE_DISABLED
    @Volatile private var available = 0L
    @Volatile private var availableName = ""
    @Volatile private var notes = ""
    @Volatile private var apkUrl: String? = null
    @Volatile private var apkSha256 = ""
    @Volatile private var apkSize = -1L
    @Volatile private var progress = 0.0
    @Volatile private var error = ""

    private val apkFile: File get() = apkFile(activity)

    init {
        current = WeakReference(this)
    }

    /** `{"state":…,"installed":…,"available":…,"name":…,"notes":…,"progress":…,"error":…}`. */
    fun stateJson(): String {
        val o = JSONObject()
        o.put("state", state)
        o.put("installed", installedCode)
        o.put("installedName", installedName)
        o.put("available", available)
        o.put("name", availableName)
        o.put("notes", notes)
        o.put("progress", progress)
        o.put("error", error)
        o.put("enabled", manifestUrl != null)
        return o.toString()
    }

    /** Looks for a newer build in the background (quietly does nothing for local builds). */
    fun check(manual: Boolean = false) {
        val url = manifestUrl ?: return
        if (!begin()) return
        thread(name = "app-update-check", isDaemon = true) {
            try {
                setState(STATE_CHECKING)
                val m = JSONObject(fetchText(url, 64 * 1024))
                val code = m.optLong("versionCode", 0L)
                val link = m.optString("apkUrl", "")
                if (code > installedCode && HostLogic.isTrustedDownload(link)) {
                    available = code
                    availableName = m.optString("versionName", "")
                    notes = m.optString("notes", "").take(400)
                    apkUrl = link
                    apkSha256 = m.optString("sha256", "").lowercase()
                    apkSize = m.optLong("size", -1L)
                    // Already downloaded on an earlier run (Android can restart the app after the
                    // player allows it to install updates): offer to install it straight away.
                    setState(if (alreadyDownloaded()) STATE_READY else STATE_AVAILABLE)
                } else {
                    // Up to date: a downloaded APK, if any, has been installed (or overtaken).
                    apkFile.delete()
                    partFile(activity).delete()
                    setState(STATE_CURRENT)
                }
            } catch (e: Throwable) {
                // No network or no release yet: an automatic check stays quiet and tries again later;
                // a check the player asked for says it couldn't reach the server.
                Log.w(TAG, "update check failed: $e")
                if (manual) {
                    error = "Couldn't reach the update server. Check your connection."
                    setState(STATE_OFFLINE)
                } else {
                    setState(STATE_IDLE)
                }
            } finally {
                checkedAt = android.os.SystemClock.elapsedRealtime()
                // The newest updater adopted our state before this was set, and its own check was
                // skipped while we ran: without this it would never look again on a long resume.
                live().checkedAt = checkedAt
                end()
            }
        }
    }

    /** Downloads the available update (if not already) and opens the installer. */
    fun install() {
        if (manifestUrl == null) return
        if (state == STATE_READY || state == STATE_PERMISSION) {
            activity.runOnUiThread { launchInstaller() }
            return
        }
        val link = apkUrl ?: return
        if (state != STATE_AVAILABLE && state != STATE_ERROR) return
        if (!begin()) return
        thread(name = "app-update-download", isDaemon = true) {
            try {
                progress = 0.0
                error = ""
                setState(STATE_DOWNLOADING)
                download(link, apkFile)
                setState(STATE_READY)
                // The Activity that started this may be gone by now: open the installer from the newest.
                val live = live()
                live.activity.runOnUiThread { live.launchInstaller() }
            } catch (e: Throwable) {
                Log.w(TAG, "update download failed", e)
                error = "Download failed. Check your connection and try again."
                setState(STATE_ERROR)
            } finally {
                end()
            }
        }
    }

    /** The player came back (e.g. from the "install unknown apps" settings): carry on if allowed now. */
    fun onResume() {
        if (state == STATE_PERMISSION && canInstall()) launchInstaller()
        // Back after a long time away: look again, quietly, unless an update is already on offer.
        val idle = state == STATE_IDLE || state == STATE_CURRENT || state == STATE_OFFLINE
        if (idle && checkedAt > 0L && android.os.SystemClock.elapsedRealtime() - checkedAt > RECHECK_AFTER_MS) check()
    }

    // ---- Internals ----

    private fun launchInstaller() {
        if (!apkFile.isFile) {
            setState(if (apkUrl != null) STATE_AVAILABLE else STATE_IDLE)
            return
        }
        if (!canInstall()) {
            // Android 8+: the player has to allow this app to install updates, once.
            setState(STATE_PERMISSION)
            try {
                activity.startActivity(Api26.unknownSourcesSettings(activity.packageName))
            } catch (e: ActivityNotFoundException) {
                Log.w(TAG, e)
            }
            return
        }
        try {
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(UpdateFileProvider.apkUri(activity), UpdateFileProvider.APK_MIME)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            setState(STATE_READY)
            activity.startActivity(intent)
        } catch (e: Throwable) {
            Log.w(TAG, e)
            error = "Android couldn't open the installer."
            setState(STATE_ERROR)
        }
    }

    private fun alreadyDownloaded(): Boolean {
        val f = apkFile
        if (!f.isFile || apkSha256.isEmpty() || (apkSize > 0 && f.length() != apkSize)) return false
        return try {
            val md = MessageDigest.getInstance("SHA-256")
            val buf = ByteArray(64 * 1024)
            f.inputStream().use { input ->
                while (true) {
                    val n = input.read(buf)
                    if (n < 0) break
                    md.update(buf, 0, n)
                }
            }
            HostLogic.hex(md.digest()) == apkSha256
        } catch (e: IOException) {
            false
        }
    }

    private fun canInstall(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || Api26.canRequestPackageInstalls(activity)

    private fun begin(): Boolean = busy.compareAndSet(false, true)

    private fun end() = busy.set(false)

    private fun setState(s: String) {
        state = s
        publish()
    }

    /** Reports our state, and passes it on to the newest updater if this one belongs to an older Activity. */
    private fun publish() {
        report(stateJson())
        val live = live()
        if (live !== this) {
            live.adopt(this)
            live.report(live.stateJson())
        }
    }

    /** The updater of the newest Activity (this one if it is the newest or the reference is gone). */
    private fun live(): AppUpdater = current?.get() ?: this

    /** Takes over the update state of [from], an older updater whose job is still running. */
    private fun adopt(from: AppUpdater) {
        available = from.available
        availableName = from.availableName
        notes = from.notes
        apkUrl = from.apkUrl
        apkSha256 = from.apkSha256
        apkSize = from.apkSize
        progress = from.progress
        error = from.error
        checkedAt = from.checkedAt
        state = from.state
    }

    private fun open(url: String): HttpURLConnection {
        val c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 10_000
        c.readTimeout = 20_000
        c.instanceFollowRedirects = true
        c.useCaches = false
        c.setRequestProperty("User-Agent", "Iliad/$installedCode")
        val code = c.responseCode
        if (code !in 200..299) {
            c.disconnect()
            throw IOException("HTTP $code")
        }
        return c
    }

    private fun fetchText(url: String, limit: Int): String {
        val c = open(url)
        try {
            val bytes = c.inputStream.use { it.readBytes() }
            if (bytes.size > limit) throw IOException("response too large")
            return String(bytes, Charsets.UTF_8)
        } finally {
            c.disconnect()
        }
    }

    /**
     * Downloads [url] to a temporary file next to [dest] and renames it to [dest] only once its size
     * and SHA-256 check out, so [dest] (what the installer reads) is never a partial or unchecked file.
     */
    private fun download(url: String, dest: File) {
        dest.parentFile?.mkdirs()
        val part = File(dest.path + ".part")
        try {
            val digest = fetchTo(url, part)
            if (apkSha256.isNotEmpty() && digest != apkSha256) throw IOException("the download was corrupted")
            // Same directory, so this is an atomic rename(2) that replaces any older APK.
            if (!part.renameTo(dest)) throw IOException("couldn't move the download into place")
        } finally {
            // Leftovers of a failed download (after a successful rename there is nothing to delete).
            part.delete()
        }
    }

    /** Downloads [url] to [dest], reporting progress, and returns the file's SHA-256 in hex. */
    private fun fetchTo(url: String, dest: File): String {
        val c = open(url)
        try {
            val total = if (apkSize > 0) apkSize else c.contentLength.toLong()
            val md = MessageDigest.getInstance("SHA-256")
            val buf = ByteArray(64 * 1024)
            var done = 0L
            var lastReport = 0.0
            c.inputStream.use { input ->
                FileOutputStream(dest).use { out ->
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        done += n
                        if (done > HostLogic.MAX_UPDATE_BYTES) throw IOException("update too large")
                        md.update(buf, 0, n)
                        out.write(buf, 0, n)
                        if (total > 0) {
                            progress = (done.toDouble() / total).coerceIn(0.0, 1.0)
                            if (progress - lastReport >= 0.04) {
                                lastReport = progress
                                publish()
                            }
                        }
                    }
                }
            }
            if (apkSize > 0 && done != apkSize) throw IOException("incomplete download")
            progress = 1.0
            return HostLogic.hex(md.digest())
        } finally {
            c.disconnect()
        }
    }

    @TargetApi(Build.VERSION_CODES.O)
    private object Api26 {
        fun canRequestPackageInstalls(activity: Activity): Boolean = activity.packageManager.canRequestPackageInstalls()

        fun unknownSourcesSettings(pkg: String): Intent =
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$pkg"))
    }

    @TargetApi(Build.VERSION_CODES.P)
    private object Api28 {
        fun versionCode(info: PackageInfo): Long = info.longVersionCode
    }

    companion object {
        private const val TAG = "Spartan"
        const val STATE_IDLE = "idle"
        const val STATE_CHECKING = "checking"
        const val STATE_CURRENT = "current"
        const val STATE_AVAILABLE = "available"
        const val STATE_DOWNLOADING = "downloading"
        const val STATE_READY = "ready"
        const val STATE_PERMISSION = "permission"
        const val STATE_ERROR = "error"
        const val STATE_OFFLINE = "offline"
        /** No manifest URL in this build: the updater never goes online and the page shows nothing. */
        const val STATE_DISABLED = "disabled"
        const val RECHECK_AFTER_MS = 60L * 60L * 1000L

        /** Set while a check or download runs, for the whole process: a job outlives its Activity. */
        private val busy = AtomicBoolean(false)

        /** The updater of the newest Activity; jobs started by older ones report through it. */
        @Volatile private var current: WeakReference<AppUpdater>? = null

        /** Where the downloaded APK lives; [UpdateFileProvider] serves exactly this file. */
        fun apkFile(context: android.content.Context): File = File(File(context.cacheDir, "updates"), "Iliad.apk")

        /** Where a download in progress goes before it is checked and renamed to [apkFile]. */
        private fun partFile(context: android.content.Context): File = File(apkFile(context).path + ".part")

        @Suppress("DEPRECATION")
        private fun versionCodeOf(info: PackageInfo): Long =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) Api28.versionCode(info) else info.versionCode.toLong()
    }
}
