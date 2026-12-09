package com.burnoutguard.app.growth

import android.app.Activity

/**
 * The platform's own store review prompt (docs/SHIFTBLOOM-GROWTH.md part 1), behind a small
 * wrapper so tests and debug builds use a fake. Shiftbloom asks Google Play's In-App Review API
 * (src/nurse); Burnout Guard never asks. Whether a prompt really shows is up to Google Play.
 */
interface StoreReview {
    /** Asks for a review over [activity]. Never throws. */
    suspend fun ask(activity: Activity)
}

/** The fake for debug builds and tests: it only records that it was asked. */
class RecordingStoreReview : StoreReview {
    /** How many times the prompt was asked for. */
    @Volatile
    var asks: Int = 0
        private set

    override suspend fun ask(activity: Activity) {
        asks++
    }
}

/** Burnout Guard: never asks. */
object NoStoreReview : StoreReview {
    override suspend fun ask(activity: Activity) = Unit
}
