package com.burnoutguard.app.growth

import android.app.Activity
import android.content.Context
import com.google.android.play.core.review.ReviewManagerFactory
import com.google.android.play.core.review.ReviewManager
import com.google.android.play.core.ktx.launchReview
import com.google.android.play.core.ktx.requestReview

/** Shiftbloom: Google Play's In-App Review in store builds, the recording fake in debug builds. */
internal fun editionStoreReview(context: Context, debug: Boolean): StoreReview =
    if (debug) RecordingStoreReview() else PlayStoreReview(context.applicationContext)

/**
 * Google Play's In-App Review API. Google Play decides whether the card shows (and limits how
 * often), and the app never learns whether the user reviewed, so nothing depends on the result.
 */
class PlayStoreReview(context: Context) : StoreReview {
    private val manager: ReviewManager by lazy { ReviewManagerFactory.create(context) }

    override suspend fun ask(activity: Activity) {
        try {
            val info = manager.requestReview()
            manager.launchReview(activity, info)
        } catch (e: kotlinx.coroutines.CancellationException) {
            throw e
        } catch (_: Exception) {
            // No Play Store, or Google Play said no: nothing to tell the user.
        }
    }
}
