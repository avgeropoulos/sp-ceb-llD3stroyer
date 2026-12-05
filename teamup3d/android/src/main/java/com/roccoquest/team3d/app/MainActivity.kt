package com.roccoquest.team3d.app

import android.app.Activity
import android.graphics.Color
import android.view.InputDevice
import android.view.RoundedCorner
import android.widget.FrameLayout
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager

class MainActivity : Activity() {
    private lateinit var gameView: GameGLView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        gameView = GameGLView(this)
        // The game sits inside the "safe area": never under the front camera's cutout or the screen's rounded
        // corners (phones and tablets alike). The strips around it are black.
        val frame = FrameLayout(this)
        frame.setBackgroundColor(Color.BLACK)
        frame.addView(gameView, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        frame.setOnApplyWindowInsetsListener { _, insets -> keepClearOfCamera(insets); insets }
        setContentView(frame)
    }

    override fun onResume() {
        super.onResume()
        hideSystemUi()
        gameView.resume()
    }

    override fun onPause() {
        gameView.pause()
        super.onPause()
    }

    override fun onDestroy() {
        gameView.release()
        super.onDestroy()
    }

    /** Margins that keep the game clear of the camera cutout and the rounded screen corners. */
    private fun keepClearOfCamera(insets: WindowInsets) {
        var l = 0; var t = 0; var r = 0; var b = 0
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            insets.displayCutout?.let { c -> l = c.safeInsetLeft; t = c.safeInsetTop; r = c.safeInsetRight; b = c.safeInsetBottom }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // A round corner cuts into the buttons in the corners (JUMP, the arrows): move in by part of its radius.
            fun corner(pos: Int) = ((insets.getRoundedCorner(pos)?.radius ?: 0) * 0.3f).toInt()
            l = maxOf(l, corner(RoundedCorner.POSITION_TOP_LEFT), corner(RoundedCorner.POSITION_BOTTOM_LEFT))
            r = maxOf(r, corner(RoundedCorner.POSITION_TOP_RIGHT), corner(RoundedCorner.POSITION_BOTTOM_RIGHT))
        }
        val lp = gameView.layoutParams as? FrameLayout.LayoutParams ?: return
        if (lp.leftMargin == l && lp.topMargin == t && lp.rightMargin == r && lp.bottomMargin == b) return
        lp.setMargins(l, t, r, b)
        gameView.layoutParams = lp
    }

    // Controllers: every button and stick move goes straight to the game.
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        // The phone's own BACK button (or back swipe): the game goes back a screen, or pauses a level.
        // (Some controllers send BACK for their B button: those go to the game as controller buttons.)
        if (event.keyCode == KeyEvent.KEYCODE_BACK && !fromController(event)) {
            if (event.action == KeyEvent.ACTION_UP && !event.isCanceled && !gameView.back()) moveTaskToBack(true)
            return true
        }
        return gameView.handleKey(event) || super.dispatchKeyEvent(event)
    }

    private fun fromController(e: KeyEvent): Boolean {
        val s = e.source
        return (s and InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD || (s and InputDevice.SOURCE_JOYSTICK) == InputDevice.SOURCE_JOYSTICK
    }

    override fun dispatchGenericMotionEvent(ev: MotionEvent): Boolean =
        gameView.onGenericMotionEvent(ev) || super.dispatchGenericMotionEvent(ev)

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemUi()
    }

    @Suppress("DEPRECATION")
    private fun hideSystemUi() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
            window.insetsController?.let {
                it.hide(WindowInsets.Type.systemBars())
                it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN)
        }
    }
}
