package com.burnoutguard.app.growth

import android.content.Context

/** Burnout Guard has no review prompt (and no In-App Review dependency). */
@Suppress("UNUSED_PARAMETER")
internal fun editionStoreReview(context: Context, debug: Boolean): StoreReview = NoStoreReview
