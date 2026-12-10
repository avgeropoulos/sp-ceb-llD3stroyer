package com.mouthband

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.util.Base64
import android.view.View
import android.view.WindowInsets
import android.widget.FrameLayout
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONObject
import java.io.File

/**
 * Mouth Band on Android: the web app in ../mouthband, served from the APK to a full-screen
 * WebView at a private https address (so the microphone and saved songs work), plus the
 * phone-only parts the page can't do itself: the microphone permission, picking a recording,
 * saving the WAV to Downloads, and updating the app from GitHub.
 */
class MainActivity : Activity() {
    private lateinit var web: WebView
    private lateinit var updater: Updater
    private var pendingMic: PermissionRequest? = null
    private var pendingFiles: ValueCallback<Array<Uri>>? = null

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        updater = Updater(this)
        window.statusBarColor = DECK
        window.navigationBarColor = DECK

        web = WebView(this)
        web.setBackgroundColor(DECK)
        // Android 15 draws apps under the status bar, the camera cut-out and the navigation bar.
        // A WebView ignores its own padding, so the page sits in a frame that is padded clear of them.
        val frame = FrameLayout(this)
        frame.setBackgroundColor(DECK)
        frame.addView(web, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        setContentView(frame)
        frame.setOnApplyWindowInsetsListener { v, insets -> padForBars(v, insets); insets }
        frame.requestApplyInsets()

        with(web.settings) {
            javaScriptEnabled = true
            domStorageEnabled = true
            mediaPlaybackRequiresUserGesture = false
            allowFileAccess = false
        }
        web.addJavascriptInterface(Bridge(), "MouthBandAndroid")
        web.webViewClient = object : WebViewClient() {
            override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
                val url = request.url
                if (url.host != HOST) return null
                val path = url.path?.trimStart('/').let { if (it.isNullOrEmpty()) "index.html" else it }
                return try {
                    WebResourceResponse(mime(path), "utf-8", assets.open(path)).apply {
                        responseHeaders = mapOf("Cache-Control" to "no-cache")
                    }
                } catch (_: Exception) {
                    WebResourceResponse("text/plain", "utf-8", 404, "Not found", null, null)
                }
            }

            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                if (request.url.host == HOST) return false
                try { startActivity(Intent(Intent.ACTION_VIEW, request.url)) } catch (_: Exception) {}
                return true
            }
        }
        web.webChromeClient = object : WebChromeClient() {
            override fun onPermissionRequest(request: PermissionRequest) {
                runOnUiThread {
                    if (PermissionRequest.RESOURCE_AUDIO_CAPTURE !in request.resources) { request.deny(); return@runOnUiThread }
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        request.grant(arrayOf(PermissionRequest.RESOURCE_AUDIO_CAPTURE))
                    } else {
                        pendingMic?.deny()
                        pendingMic = request
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_MIC)
                    }
                }
            }

            override fun onShowFileChooser(view: WebView, callback: ValueCallback<Array<Uri>>, params: FileChooserParams): Boolean {
                pendingFiles?.onReceiveValue(null)
                pendingFiles = callback
                val pick = Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*")
                return try {
                    startActivityForResult(Intent.createChooser(pick, "Pick a recording"), REQ_FILE); true
                } catch (_: Exception) {
                    pendingFiles = null; false
                }
            }
        }
        if (savedInstanceState != null) web.restoreState(savedInstanceState) else web.loadUrl("https://$HOST/index.html")
        handleInstallStatus(intent)
    }

    @Suppress("DEPRECATION")
    private fun padForBars(v: View, insets: WindowInsets) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            v.setPadding(bars.left, bars.top, bars.right, bars.bottom)
        } else {
            v.setPadding(insets.systemWindowInsetLeft, insets.systemWindowInsetTop, insets.systemWindowInsetRight, insets.systemWindowInsetBottom)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        web.saveState(outState)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, results)
        if (requestCode != REQ_MIC) return
        val req = pendingMic ?: return
        pendingMic = null
        if (results.firstOrNull() == PackageManager.PERMISSION_GRANTED) req.grant(arrayOf(PermissionRequest.RESOURCE_AUDIO_CAPTURE))
        else req.deny()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_FILE) return
        val uri = data?.data
        pendingFiles?.onReceiveValue(if (resultCode == RESULT_OK && uri != null) arrayOf(uri) else null)
        pendingFiles = null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleInstallStatus(intent)
    }

    override fun onPause() {
        super.onPause()
        js("window.mbPaused && mbPaused()")
    }

    override fun onDestroy() {
        web.destroy()
        super.onDestroy()
    }

    /** Android reports on the update here: first it needs you to confirm, then it says how it went. */
    private fun handleInstallStatus(intent: Intent?) {
        if (intent?.action != Updater.ACTION_INSTALL_STATUS) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (confirm != null) startActivity(confirm)
            }
            PackageInstaller.STATUS_SUCCESS -> {}
            PackageInstaller.STATUS_FAILURE_ABORTED -> js("mbUpdate('cancelled')")
            else -> {
                val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "it was not installed"
                js("mbUpdate('error', ${JSONObject.quote(msg)})")
            }
        }
    }

    private fun js(code: String) = runOnUiThread { if (::web.isInitialized) web.evaluateJavascript(code, null) }

    /** What the page can ask of the phone, as window.MouthBandAndroid. Runs on a background thread. */
    inner class Bridge {
        @JavascriptInterface fun version(): String = updater.installedBuild.toString()

        @JavascriptInterface fun checkUpdate() = runOnUiThread {
            updater.checkLatest { latest -> js("mbUpdate('checked', ${latest ?: -1}, ${updater.installedBuild})") }
        }

        @JavascriptInterface fun installUpdate() = runOnUiThread {
            if (!updater.ensureCanInstall()) { js("mbUpdate('permission')"); return@runOnUiThread }
            js("mbUpdate('progress', 0)")
            updater.install(
                progress = { p -> js("mbUpdate('progress', $p)") },
                failed = { msg -> js("mbUpdate('error', ${JSONObject.quote(msg)})") },
            )
        }

        /** Saves a WAV (base64) to the phone's Downloads folder; returns where, or "" if it failed. */
        @JavascriptInterface fun saveWav(base64: String, name: String): String = try {
            val bytes = Base64.decode(base64, Base64.DEFAULT)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, "audio/wav")
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                }
                val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: error("no Downloads")
                contentResolver.openOutputStream(uri).use { it!!.write(bytes) }
            } else {
                if (checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                    requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQ_STORAGE)
                    error("allow storage, then save again")
                }
                @Suppress("DEPRECATION")
                val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS).apply { mkdirs() }
                File(dir, name).writeBytes(bytes)
            }
            "Downloads"
        } catch (_: Exception) { "" }
    }

    private fun mime(path: String) = when (path.substringAfterLast('.').lowercase()) {
        "html" -> "text/html"
        "js" -> "application/javascript"
        "css" -> "text/css"
        "png" -> "image/png"
        "svg" -> "image/svg+xml"
        "json" -> "application/json"
        else -> "application/octet-stream"
    }

    companion object {
        /** The page's private address; nothing is fetched from it, every request is answered from the APK. */
        const val HOST = "appassets.androidplatform.net"
        const val DECK = 0xFF121318.toInt()
        const val REQ_MIC = 1
        const val REQ_FILE = 2
        const val REQ_STORAGE = 3
    }
}
