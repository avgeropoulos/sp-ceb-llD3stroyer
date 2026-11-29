package com.burnoutguard.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.core.ContentLibrary
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** PRODUCT-v3 "Send feedback". */
@RunWith(AndroidJUnit4::class)
class FeedbackTest {

    @Test
    fun goesToTheSupportAddressFromTheContentFile() {
        assertEquals(ContentLibrary.current.supportEmail, Feedback.address)
        assertTrue(Feedback.address.contains('@'))

        val intent = Feedback.intent()
        assertEquals(Intent.ACTION_SENDTO, intent.action)
        assertEquals("mailto", intent.data?.scheme)
        assertTrue(intent.data.toString().startsWith("mailto:${Feedback.address}?"))
        assertArrayEquals(arrayOf(Feedback.address), intent.getStringArrayExtra(Intent.EXTRA_EMAIL))
    }

    @Test
    fun subjectAndBody() {
        assertEquals("\n\nApp: Android 1.0 (build 7), Android 14", Feedback.body("1.0", 7, "14"))

        val intent = Feedback.intent(address = "help@example.org", body = Feedback.body("1.0", 7, "14"))
        assertEquals("Burnout Guard feedback", intent.getStringExtra(Intent.EXTRA_SUBJECT))
        assertEquals("\n\nApp: Android 1.0 (build 7), Android 14", intent.getStringExtra(Intent.EXTRA_TEXT))
        // The mailto: query carries the same subject and body, for apps that read only that.
        val query = Uri.parse("http://x/?" + intent.data!!.encodedQuery)
        assertEquals("Burnout Guard feedback", query.getQueryParameter("subject"))
        assertEquals("\n\nApp: Android 1.0 (build 7), Android 14", query.getQueryParameter("body"))
    }

    @Test
    fun defaultBodyHasOnlyVersionsAndNoCheckInData() {
        val body = Feedback.body()
        assertEquals(
            "\n\nApp: Android ${BuildConfig.VERSION_NAME} (build ${BuildConfig.VERSION_CODE}), Android ${Build.VERSION.RELEASE}",
            body,
        )
        val lower = body.lowercase()
        listOf("sleep", "energy", "mood", "strain", "downtime", "lunch", "check-in", "nudge", "breath").forEach {
            assertFalse("Body mentions $it", lower.contains(it))
        }
        assertEquals(body, Feedback.intent().getStringExtra(Intent.EXTRA_TEXT))
    }
}
