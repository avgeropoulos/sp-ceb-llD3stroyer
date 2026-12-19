package com.iliad

import android.annotation.SuppressLint
import android.annotation.TargetApi
import android.app.Activity
import android.app.AlertDialog
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.res.Configuration
import android.graphics.Color
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.view.Window
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.webkit.WebSettings
import android.webkit.WebView
import android.widget.FrameLayout
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher

/**
 * Hosts the game in a full-screen [WebView] served by [AssetServer], with [NativeBridge] exposed
 * as `window.SpartanNative`. Handles the starting orientation, immersive mode, display cutouts,
 * back, the WebView version check and renderer crashes.
 */
class MainActivity : Activity() {
    private lateinit var root: FrameLayout
    private lateinit var bridge: NativeBridge
    private lateinit var updater: AppUpdater
    private var updateChecked = false
    private var webView: WebView? = null
    private var isResumedNow = false
    private var backCallback: Any? = null
    private var dialog: AlertDialog? = null

    /** Display-cutout safe insets in physical px: left, top, right, bottom. */
    private val cutout = IntArray(4)
    private val rendererDeaths = ArrayList<Long>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val attrs = window.attributes
        attrs.preferredRefreshRate = 60f
        prefer60HzMode(attrs)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) Api28.cutoutShortEdges(attrs)
        window.attributes = attrs
        // Start in the orientation the game last asked for (portrait for the hilt grip), before any
        // view exists. The manifest's sensorLandscape is only the first-install default.
        val orientation = storedOrientation()
        try {
            requestedOrientation = HostLogic.requestedOrientation(false, orientation, false)
        } catch (e: Throwable) {
            Log.w(TAG, e)
        }

        root = FrameLayout(this)
        root.setBackgroundColor(Color.BLACK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            root.setOnApplyWindowInsetsListener { v, insets ->
                onCutoutInsets(insets)
                v.onApplyWindowInsets(insets)
            }
        }
        setContentView(root)

        bridge = NativeBridge(this, orientation)
        updater = AppUpdater(this) { json ->
            runOnUiThread {
                webView?.evaluateJavascript("window.dispatchEvent(new CustomEvent('appupdate',{detail:$json}))", null)
            }
        }
        bridge.updater = updater
        try {
            WebView.setWebContentsDebuggingEnabled((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0)
        } catch (e: Throwable) {
            Log.w(TAG, e)
        }
        if (createWebView(recovering = false)) checkEngine()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backCallback = Api33.registerBack(this) { handleBack() }
        }
    }

    /** The orientation family NativeBridge.lockOrientation last persisted ("landscape" if none). */
    private fun storedOrientation(): String = try {
        val prefs = getSharedPreferences(HostLogic.HOST_PREFS, MODE_PRIVATE)
        HostLogic.orientationFamily(prefs.getString(HostLogic.PREF_ORIENTATION, null))
    } catch (e: Throwable) {
        Log.w(TAG, e)
        "landscape"
    }

    /** Builds the WebView, adds it to the layout and loads the game. False if WebView is unavailable. */
    @SuppressLint("SetJavaScriptEnabled", "JavascriptInterface")
    private fun createWebView(recovering: Boolean): Boolean {
        val wv = try {
            WebView(this)
        } catch (e: Throwable) {
            // No WebView provider installed or enabled, or it is being updated right now.
            Log.e(TAG, "WebView unavailable", e)
            showWebViewMissing()
            return false
        }
        wv.setBackgroundColor(Color.BLACK)
        wv.isLongClickable = false
        wv.setOnLongClickListener { true }
        wv.isHapticFeedbackEnabled = false
        wv.overScrollMode = View.OVER_SCROLL_NEVER
        wv.isVerticalScrollBarEnabled = false
        wv.isHorizontalScrollBarEnabled = false
        val s = wv.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.mediaPlaybackRequiresUserGesture = false
        s.allowFileAccess = false
        s.allowContentAccess = false
        s.setSupportZoom(false)
        s.builtInZoomControls = false
        s.displayZoomControls = false
        s.textZoom = 100
        wv.webViewClient = AssetServer(
            assets,
            pageStarted = { bridge.onNewPage() },
            pageFinished = { onPageFinished() },
            rendererGone = { view, crashed -> onRendererGone(view, crashed) },
        )
        root.addView(wv, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        webView = wv
        // WebView timers are process-wide: match them to our state, since a replacement can be
        // built while paused, or after onPause/onResume ran with no WebView at all.
        if (isResumedNow) {
            wv.resumeTimers()
        } else if (recovering) {
            wv.onPause()
            wv.pauseTimers()
        }
        wv.addJavascriptInterface(bridge, "SpartanNative")
        wv.loadUrl(HostLogic.START_URL + "?view=" + getString(R.string.view_mode))
        wv.requestFocus()
        return true
    }

    override fun onPause() {
        super.onPause()
        isResumedNow = false
        val wv = webView
        wv?.evaluateJavascript("window.dispatchEvent(new Event('nativepause'))", null)
        bridge.onPause()
        if (wv != null) {
            wv.onPause()
            wv.pauseTimers()
        }
    }

    override fun onResume() {
        super.onResume()
        isResumedNow = true
        val wv = webView
        if (wv != null) {
            wv.resumeTimers()
            wv.onResume()
        }
        bridge.onResume()
        updater.onResume()
        applyImmersive()
        wv?.evaluateJavascript("window.dispatchEvent(new Event('nativeresume'))", null)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applyImmersive()
        } else if (isResumedNow) {
            // The notification shade, power menu or a system dialog took focus without pausing us.
            webView?.evaluateJavascript("window.dispatchEvent(new Event('nativeblur'))", null)
        }
    }

    /** A rotation lands here (the manifest's configChanges), never as a recreated Activity. */
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        bridge.updateRotation()
    }

    override fun onDestroy() {
        dialog?.dismiss()
        dialog = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) Api33.unregisterBack(this, backCallback)
        backCallback = null
        if (::bridge.isInitialized) bridge.release()
        val wv = webView
        webView = null
        if (wv != null) {
            (wv.parent as? ViewGroup)?.removeView(wv)
            wv.destroy()
        }
        super.onDestroy()
    }

    // ---- Back ----

    /** API 24–32. On API 33+ back arrives through the OnBackInvokedCallback instead. */
    @Suppress("OVERRIDE_DEPRECATION")
    // ---- Game controllers (Iliad Heroes; ui/gamepad.js) ----
    // WebView does not reliably pass a Bluetooth controller to the page's Gamepad API, so its keys
    // and sticks are forwarded here, in the standard mapping's button order, and consumed.
    private val padAxes = FloatArray(8)

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val index = padButtonIndex(event)
        val wv = webView
        if (index >= 0 && wv != null) {
            if (event.repeatCount == 0 && (event.action == KeyEvent.ACTION_DOWN || event.action == KeyEvent.ACTION_UP)) {
                val down = if (event.action == KeyEvent.ACTION_DOWN) 1 else 0
                wv.evaluateJavascript("window.__padButton&&window.__padButton($index,$down)", null)
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        val src = event.source
        val wv = webView
        val stick = (src and InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK ||
            (src and InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD
        if (stick && event.action == MotionEvent.ACTION_MOVE && wv != null) {
            val dev = event.device
            fun axis(a: Int): Float = if (dev == null || dev.getMotionRange(a, event.source) != null) event.getAxisValue(a) else 0f
            // Right stick: Z/RZ on most controllers, RX/RY on some.
            val rzRange = dev?.getMotionRange(MotionEvent.AXIS_RZ, event.source)
            val rx = if (rzRange != null) axis(MotionEvent.AXIS_Z) else axis(MotionEvent.AXIS_RX)
            val ry = if (rzRange != null) axis(MotionEvent.AXIS_RZ) else axis(MotionEvent.AXIS_RY)
            val lt = maxOf(axis(MotionEvent.AXIS_LTRIGGER), axis(MotionEvent.AXIS_BRAKE))
            val rt = maxOf(axis(MotionEvent.AXIS_RTRIGGER), axis(MotionEvent.AXIS_GAS))
            val v = floatArrayOf(axis(MotionEvent.AXIS_X), axis(MotionEvent.AXIS_Y), rx, ry, lt, rt, axis(MotionEvent.AXIS_HAT_X), axis(MotionEvent.AXIS_HAT_Y))
            var changed = false
            for (i in 0 until 8) {
                if (Math.abs(v[i] - padAxes[i]) > 0.01f) changed = true
                padAxes[i] = v[i]
            }
            if (changed) {
                val sb = StringBuilder("window.__padAxes&&window.__padAxes(")
                for (i in 0 until 8) {
                    if (i > 0) sb.append(',')
                    sb.append(Math.round(v[i] * 1000) / 1000.0)
                }
                sb.append(')')
                wv.evaluateJavascript(sb.toString(), null)
            }
            return true
        }
        return super.dispatchGenericMotionEvent(event)
    }

    /** The standard-mapping index of a controller key (0 A … 16 Home), or -1 if it is not one. */
    private fun padButtonIndex(event: KeyEvent): Int {
        val src = event.source
        val fromPad = (src and InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD ||
            (src and InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK
        val dpadFromPad = fromPad || (src and InputDevice.SOURCE_DPAD) == InputDevice.SOURCE_DPAD && event.device?.let { (it.sources and InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD } == true
        return when (event.keyCode) {
            KeyEvent.KEYCODE_BUTTON_A -> 0
            KeyEvent.KEYCODE_BUTTON_B -> 1
            KeyEvent.KEYCODE_BUTTON_X -> 2
            KeyEvent.KEYCODE_BUTTON_Y -> 3
            KeyEvent.KEYCODE_BUTTON_L1 -> 4
            KeyEvent.KEYCODE_BUTTON_R1 -> 5
            KeyEvent.KEYCODE_BUTTON_L2 -> 6
            KeyEvent.KEYCODE_BUTTON_R2 -> 7
            KeyEvent.KEYCODE_BUTTON_SELECT -> 8
            KeyEvent.KEYCODE_BUTTON_START -> 9
            KeyEvent.KEYCODE_BUTTON_THUMBL -> 10
            KeyEvent.KEYCODE_BUTTON_THUMBR -> 11
            KeyEvent.KEYCODE_DPAD_UP -> if (dpadFromPad) 12 else -1
            KeyEvent.KEYCODE_DPAD_DOWN -> if (dpadFromPad) 13 else -1
            KeyEvent.KEYCODE_DPAD_LEFT -> if (dpadFromPad) 14 else -1
            KeyEvent.KEYCODE_DPAD_RIGHT -> if (dpadFromPad) 15 else -1
            KeyEvent.KEYCODE_BUTTON_MODE -> 16
            else -> -1
        }
    }

    override fun onBackPressed() {
        handleBack()
    }

    /** Asks the game (`window.__onBack`) to handle back; anything but `true` closes the app. */
    private fun handleBack() {
        val wv = webView
        if (wv == null) {
            finish()
            return
        }
        wv.evaluateJavascript(BACK_SCRIPT) { result ->
            // Like a launcher Back on Android 12+: send the game to the background instead of
            // destroying it, so coming back is instant rather than a full reload.
            if (result != "true" && !isFinishing && !moveTaskToBack(true)) finish()
        }
    }

    // ---- Immersive mode and cutouts ----

    private fun applyImmersive() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Api30.hideSystemBars(window)
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN)
        }
    }

    /** API 28+. Stores the cutout's safe insets and sends them to the page when they change. */
    private fun onCutoutInsets(insets: WindowInsets) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
        val l = cutout[0]
        val t = cutout[1]
        val r = cutout[2]
        val b = cutout[3]
        Api28.safeInsets(insets, cutout)
        if (l != cutout[0] || t != cutout[1] || r != cutout[2] || b != cutout[3]) pushCutoutInsets()
    }

    private fun onPageFinished() {
        pushCutoutInsets()
        // Look for a newer version once per launch, after the game has had time to start.
        if (!updateChecked) {
            updateChecked = true
            root.postDelayed({ if (!isFinishing) updater.check() }, UPDATE_CHECK_DELAY_MS)
        }
    }

    /** Sets `--sai-left/top/right/bottom` (CSS px) on the page. Also runs in onPageFinished. */
    private fun pushCutoutInsets() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
        val wv = webView ?: return
        val d = resources.displayMetrics.density.takeIf { it > 0f } ?: 1f
        val js = HostLogic.insetsScript(cutout[0] / d, cutout[1] / d, cutout[2] / d, cutout[3] / d)
        wv.evaluateJavascript(js, null)
    }

    // ---- WebView engine check and recovery ----

    /** Warns once at start if the WebView is older than Chrome 94 (no class static blocks, no import maps). */
    private fun checkEngine() {
        val ua = try {
            WebSettings.getDefaultUserAgent(this)
        } catch (e: Throwable) {
            Log.w(TAG, e)
            null
        }
        val major = HostLogic.chromeMajor(ua)
        if (major == 0 || major >= HostLogic.MIN_CHROME) return
        showDialog(
            "Update Android System WebView",
            getString(R.string.app_name) + " needs Android System WebView (or Chrome) version ${HostLogic.MIN_CHROME} or newer. " +
                "This phone has version $major.",
            "Update", { openStore(webViewPackage()) },
            "Not now", {},
        )
    }

    private fun showWebViewMissing() {
        showDialog(
            "Android System WebView needed",
            getString(R.string.app_name) + " runs in Android System WebView, which is missing, disabled or being updated. " +
                "Install or enable it, then start the game again.",
            "Open Play Store", {
                openStore(webViewPackage())
                finish()
            },
            "Close", { finish() },
            cancelable = false,
        )
    }

    /** Replaces a dead renderer's WebView with a fresh one; gives up after 3 deaths in a minute. */
    private fun onRendererGone(view: WebView, crashed: Boolean): Boolean {
        Log.e(TAG, "WebView renderer gone, crashed=$crashed")
        (view.parent as? ViewGroup)?.removeView(view)
        if (view === webView) webView = null
        view.destroy()
        if (isFinishing || isDestroyed) return true
        val now = SystemClock.elapsedRealtime()
        rendererDeaths.removeAll { now - it > 60_000L }
        rendererDeaths.add(now)
        if (rendererDeaths.size >= 3) {
            showDialog(
                "The battle was interrupted",
                "The game's renderer stopped several times. This can happen when the phone runs low on memory.",
                "Try again", {
                    rendererDeaths.clear()
                    createWebView(recovering = true)
                },
                "Close", { finish() },
                cancelable = false,
            )
        } else {
            createWebView(recovering = true)
        }
        return true
    }

    private fun webViewPackage(): String {
        val current = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Api26.webViewPackage() else null
        return current ?: "com.google.android.webview"
    }

    private fun openStore(pkg: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$pkg")))
        } catch (e: ActivityNotFoundException) {
            try {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$pkg")))
            } catch (e2: ActivityNotFoundException) {
                Log.w(TAG, "no store or browser", e2)
            }
        }
    }

    private fun showDialog(
        title: String,
        message: String,
        positive: String,
        onPositive: () -> Unit,
        negative: String,
        onNegative: () -> Unit,
        cancelable: Boolean = true,
    ) {
        if (isFinishing || isDestroyed) return
        dialog?.dismiss()
        dialog = AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle(title)
            .setMessage(message)
            .setPositiveButton(positive) { _, _ -> onPositive() }
            .setNegativeButton(negative) { _, _ -> onNegative() }
            .setCancelable(cancelable)
            .show()
    }

    /**
     * Some OEM "high refresh" modes ignore preferredRefreshRate; a 60 Hz display mode at the current
     * resolution is honoured more reliably, and the game paces itself to 60 fps anyway.
     */
    private fun prefer60HzMode(attrs: WindowManager.LayoutParams) {
        try {
            val display = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) Api30.display(this) else null)
                ?: @Suppress("DEPRECATION") windowManager.defaultDisplay
                ?: return
            val current = display.mode
            var best: android.view.Display.Mode? = null
            for (m in display.supportedModes) {
                if (m.physicalWidth != current.physicalWidth || m.physicalHeight != current.physicalHeight) continue
                if (best == null || kotlin.math.abs(m.refreshRate - 60f) < kotlin.math.abs(best.refreshRate - 60f)) best = m
            }
            if (best != null && kotlin.math.abs(best.refreshRate - 60f) < 1f) attrs.preferredDisplayModeId = best.modeId
        } catch (e: Throwable) {
            Log.w(TAG, e)
        }
    }

    // ---- Version-specific calls, kept in their own classes so older runtimes never resolve them ----

    @TargetApi(Build.VERSION_CODES.O)
    private object Api26 {
        fun webViewPackage(): String? = WebView.getCurrentWebViewPackage()?.packageName
    }

    @TargetApi(Build.VERSION_CODES.P)
    private object Api28 {
        fun cutoutShortEdges(attrs: WindowManager.LayoutParams) {
            attrs.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        fun safeInsets(insets: WindowInsets, out: IntArray) {
            val c = insets.displayCutout
            out[0] = c?.safeInsetLeft ?: 0
            out[1] = c?.safeInsetTop ?: 0
            out[2] = c?.safeInsetRight ?: 0
            out[3] = c?.safeInsetBottom ?: 0
        }
    }

    @TargetApi(Build.VERSION_CODES.R)
    private object Api30 {
        fun display(activity: Activity): android.view.Display? = activity.display

        fun hideSystemBars(window: Window) {
            // Needed on API 30–34; API 35 makes targetSdk-35 apps edge-to-edge and deprecates it.
            @Suppress("DEPRECATION")
            window.setDecorFitsSystemWindows(false)
            window.insetsController?.let {
                it.hide(WindowInsets.Type.systemBars())
                it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        }
    }

    @TargetApi(Build.VERSION_CODES.TIRAMISU)
    private object Api33 {
        fun registerBack(activity: Activity, onBack: () -> Unit): Any {
            val callback = OnBackInvokedCallback { onBack() }
            activity.onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT, callback)
            return callback
        }

        fun unregisterBack(activity: Activity, callback: Any?) {
            if (callback is OnBackInvokedCallback) activity.onBackInvokedDispatcher.unregisterOnBackInvokedCallback(callback)
        }
    }

    private companion object {
        const val TAG = "Spartan"
        const val UPDATE_CHECK_DELAY_MS = 4000L
        const val BACK_SCRIPT =
            "(function(){try{return !!(window.__onBack&&window.__onBack())}catch(e){return false}})()"
    }
}
