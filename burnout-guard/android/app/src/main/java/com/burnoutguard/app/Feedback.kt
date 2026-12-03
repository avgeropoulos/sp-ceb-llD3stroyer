package com.burnoutguard.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.net.toUri
import com.burnoutguard.core.ContentLibrary

/**
 * Settings > About > "Send feedback" (PRODUCT-v3). An email to the support
 * address from the content file with only the app and Android versions in it:
 * nothing about the user or their check-ins.
 */
object Feedback {
    /** "Burnout Guard feedback" or "Nurse Burnout Guard feedback". */
    val SUBJECT: String get() = "${AppEdition.name} feedback"
    const val PLATFORM = "Android"

    /** links.supportEmail from the content file (the content loader falls back to teamsEmail). */
    val address: String
        get() = ContentLibrary.current.supportEmail.ifBlank { ContentLibrary.current.teamsEmail }

    /** Two blank lines for the user to write in, then the versions. */
    fun body(
        versionName: String = BuildConfig.VERSION_NAME,
        versionCode: Int = BuildConfig.VERSION_CODE,
        osVersion: String = Build.VERSION.RELEASE.orEmpty(),
    ): String = "\n\nApp: $PLATFORM $versionName (build $versionCode), Android $osVersion"

    /** An ACTION_SENDTO mailto: intent, so only email apps offer to handle it. */
    fun intent(address: String = this.address, body: String = body()): Intent {
        val uri = "mailto:$address?subject=${Uri.encode(SUBJECT)}&body=${Uri.encode(body)}".toUri()
        return Intent(Intent.ACTION_SENDTO, uri)
            // Some email apps read the extras instead of the mailto: query.
            .putExtra(Intent.EXTRA_EMAIL, arrayOf(address))
            .putExtra(Intent.EXTRA_SUBJECT, SUBJECT)
            .putExtra(Intent.EXTRA_TEXT, body)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
