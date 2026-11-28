package com.burnoutguard.app.content

import com.burnoutguard.core.ContentConfig
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.ContentPack
import com.burnoutguard.core.ContentUpdate
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.Properties
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/** Downloads one public file. Throws [IOException] on any failure. */
fun interface ContentFetcher {
    fun fetch(url: String): ByteArray
}

/**
 * Plain HTTPS GET with short timeouts. Sends nothing about the user or the
 * device: no query parameters, no cookies (the app never installs a
 * CookieHandler), no extra headers, no HTTP cache (so no ETags either). Only
 * what Android's HTTP stack sends by default goes out.
 */
class HttpsContentFetcher(
    private val connectTimeoutMs: Int = 10_000,
    private val readTimeoutMs: Int = 15_000,
    private val maxBytes: Int = 1_000_000,
) : ContentFetcher {
    override fun fetch(url: String): ByteArray {
        val address = URL(url)
        if (address.protocol != "https") throw IOException("Content updates must use HTTPS")
        val connection = address.openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = connectTimeoutMs
            connection.readTimeout = readTimeoutMs
            connection.useCaches = false
            connection.instanceFollowRedirects = true
            connection.doInput = true
            if (connection.responseCode != HttpURLConnection.HTTP_OK) throw IOException("HTTP ${connection.responseCode}")
            // HttpURLConnection never follows a redirect to another protocol, but check anyway.
            if (connection.url.protocol != "https") throw IOException("Redirected away from HTTPS")
            connection.inputStream.use { input ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(16 * 1024)
                while (true) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > maxBytes) throw IOException("Content file is too large")
                }
                return out.toByteArray()
            }
        } finally {
            connection.disconnect()
        }
    }
}

/**
 * Keeps the app's research, articles, story and links up to date.
 *
 * A downloaded file is used only if [ContentUpdate.accept] says its signature
 * matches [publicKey], it is newer than what the app uses now, and it is
 * usable. It is then saved in the app's private storage ([directory]) and
 * checked again, against the built-in copy, every time the app starts.
 * Failures are silent: the app keeps the content it has. Nothing is logged.
 */
class ContentUpdater(
    private val directory: File,
    private val fetcher: ContentFetcher = HttpsContentFetcher(),
    private val publicKey: String = ContentConfig.PUBLIC_KEY,
    private val url: String = ContentConfig.URL,
    private val clock: () -> Long = System::currentTimeMillis,
    private val io: CoroutineDispatcher = Dispatchers.IO,
) {
    enum class Result { UPDATED, UP_TO_DATE, FAILED }

    private val contentFile = File(directory, "content.json")
    private val signatureFile = File(directory, "content.json.sig")
    private val stateFile = File(directory, "check-times.properties")
    private val mutex = Mutex()

    private val _contentVersion = MutableStateFlow(0L)
    /** The version of the content in use. Changes when a newer file is verified and used. */
    val contentVersion: StateFlow<Long> = _contentVersion.asStateFlow()

    private val _lastChecked = MutableStateFlow<Long?>(null)
    /** When the content file was last downloaded and compared (epoch millis), or null. */
    val lastChecked: StateFlow<Long?> = _lastChecked.asStateFlow()

    private var lastAttempt: Long? = null

    /**
     * Uses the saved download if it is still valid and newer than the built-in
     * copy; otherwise deletes it. Call once at app start, before any UI.
     */
    fun loadSaved() {
        readTimes()
        val pack = savedPack()
        if (pack != null) {
            ContentLibrary.use(pack)
        } else {
            deleteSaved()
            ContentLibrary.useBundled()
        }
        _contentVersion.value = ContentLibrary.current.version
    }

    /** True when the last attempt was 24 hours ago or more (or never, or the clock went back). */
    fun isDue(): Boolean {
        val last = lastAttempt ?: return true
        val now = clock()
        return now < last || now - last >= CHECK_INTERVAL_MS
    }

    /** Checks for new content if the last attempt was over 24 hours ago. Returns null when not due. */
    suspend fun checkIfDue(): Result? = mutex.withLock {
        if (!isDue()) null else withContext(io) { check() }
    }

    /** Checks now (the "Check for updates" button). Concurrent calls wait for each other. */
    suspend fun checkNow(): Result = mutex.withLock { withContext(io) { check() } }

    private fun check(): Result {
        val now = clock()
        lastAttempt = now
        writeTimes()
        val data: ByteArray
        val signature: String
        try {
            data = fetcher.fetch(url)
            signature = fetcher.fetch("$url.sig").toString(Charsets.UTF_8)
        } catch (_: Exception) {
            return Result.FAILED
        }
        _lastChecked.value = now
        writeTimes()
        val pack = ContentUpdate.accept(data, signature, ContentLibrary.current.version, publicKey) ?: return Result.UP_TO_DATE
        try {
            save(data, signature)
        } catch (_: IOException) {
            // Use it for this session anyway; it is verified. Next start uses the built-in copy.
        }
        ContentLibrary.use(pack)
        _contentVersion.value = pack.version
        return Result.UPDATED
    }

    private fun savedPack(): ContentPack? = try {
        if (!contentFile.isFile || !signatureFile.isFile) {
            null
        } else {
            ContentUpdate.accept(contentFile.readBytes(), signatureFile.readText(), ContentLibrary.bundled.version, publicKey)
        }
    } catch (_: Exception) {
        null
    }

    /** Writes each file to a temporary name, then renames it into place. */
    private fun save(data: ByteArray, signature: String) {
        if (!directory.isDirectory && !directory.mkdirs()) throw IOException("Cannot create content directory")
        writeAtomically(contentFile, data)
        writeAtomically(signatureFile, signature.toByteArray(Charsets.UTF_8))
    }

    private fun writeAtomically(target: File, bytes: ByteArray) {
        val temp = File(target.parentFile, target.name + ".tmp")
        temp.outputStream().use { out ->
            out.write(bytes)
            out.fd.sync()
        }
        if (!temp.renameTo(target)) {
            temp.delete()
            throw IOException("Cannot save ${target.name}")
        }
    }

    private fun deleteSaved() {
        contentFile.delete()
        signatureFile.delete()
        File(directory, contentFile.name + ".tmp").delete()
        File(directory, signatureFile.name + ".tmp").delete()
    }

    private fun readTimes() {
        try {
            if (!stateFile.isFile) return
            val props = Properties().apply { stateFile.inputStream().use { load(it) } }
            lastAttempt = props.getProperty(KEY_ATTEMPT)?.toLongOrNull()
            _lastChecked.value = props.getProperty(KEY_CHECKED)?.toLongOrNull()
        } catch (_: Exception) {
            stateFile.delete()
        }
    }

    private fun writeTimes() {
        try {
            if (!directory.isDirectory && !directory.mkdirs()) return
            val props = Properties()
            lastAttempt?.let { props.setProperty(KEY_ATTEMPT, it.toString()) }
            _lastChecked.value?.let { props.setProperty(KEY_CHECKED, it.toString()) }
            val bytes = ByteArrayOutputStream().also { props.store(it, null) }.toByteArray()
            writeAtomically(stateFile, bytes)
        } catch (_: IOException) {
            // Not saved: the next start may check a little early. Harmless.
        }
    }

    companion object {
        const val CHECK_INTERVAL_MS: Long = 24L * 60 * 60 * 1000
        private const val KEY_ATTEMPT = "lastAttempt"
        private const val KEY_CHECKED = "lastChecked"
    }
}
