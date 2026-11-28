package com.burnoutguard.app

/**
 * EDIT ME before publishing on Google Play: these must point at real pages and
 * a real inbox. The same placeholders are in the iOS app's AppLinks.swift.
 */
object AppLinks {
    const val TERMS = "https://example.com/burnout-guard/terms"
    const val PRIVACY = "https://example.com/burnout-guard/privacy"

    /** Where "Bring Burnout Guard to your team" emails go. EDIT ME. */
    const val TEAMS_EMAIL = "teams@example.com"

    /** Google Play's page for entering a promo code. */
    const val REDEEM = "https://play.google.com/redeem"

    /** Google Play's subscription page for this app's subscription. */
    fun manageSubscription(packageName: String, productId: String): String =
        "https://play.google.com/store/account/subscriptions?sku=$productId&package=$packageName"

    /**
     * Where opted-in anonymous weekly summaries would be sent. While this is
     * null nothing is ever uploaded, whatever the user's setting. The Android
     * app has no INTERNET permission, so setting this alone is not enough.
     */
    val insightsEndpoint: String? = null
}
