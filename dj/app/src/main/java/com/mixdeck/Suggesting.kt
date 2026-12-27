package com.mixdeck

import android.content.Context
import android.net.ConnectivityManager
import android.os.PowerManager
import java.io.File

/** What suggestions need from the phone. */
object Suggesting {
    /** Quick looks at YouTube songs: pieces and results in a cache folder, two at a time. */
    fun quickLook(ctx: Context) = QuickLook(File(ctx.cacheDir, "quick"), { f, p -> Decoder.decode(f, QuickPiece.SECONDS + 10, p) }, parallel = 2)

    /** Suggestions may be got ready unasked: on Wi-Fi (nothing that counts megabytes), and not while the phone saves its battery. */
    fun mayPrepare(ctx: Context): Boolean = runCatching {
        val net = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val power = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
        net.activeNetwork != null && !net.isActiveNetworkMetered && !power.isPowerSaveMode
    }.getOrDefault(false)

    /** What Auto DJ may do with the connection. */
    fun net(ctx: Context): AutoPicker.Net = runCatching {
        val net = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        if (net.activeNetwork == null) AutoPicker.Net.NONE else if (mayPrepare(ctx)) AutoPicker.Net.FREE else AutoPicker.Net.METERED
    }.getOrDefault(AutoPicker.Net.METERED)
}
