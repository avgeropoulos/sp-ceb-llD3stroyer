package com.burnoutguard.app

import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.ShiftbloomGrowth

/**
 * Terms, privacy and the teams inbox come from the content file
 * (content/links.json, built into :core and updatable by a signed download),
 * so they follow [ContentLibrary.current]. EDIT ME there before publishing.
 */
object AppLinks {
    val TERMS: String get() = ContentLibrary.current.termsUrl
    val PRIVACY: String get() = ContentLibrary.current.privacyUrl

    /** Shiftbloom's team footer "Email us" (docs/SHIFTBLOOM-TRUST.md SB-03): the support inbox, else the teams one. */
    val SUPPORT_EMAIL: String get() = ContentLibrary.current.supportEmail.ifBlank { ContentLibrary.current.teamsEmail }

    /** Where "Bring Burnout Guard to your team" emails go. */
    val TEAMS_EMAIL: String get() = ContentLibrary.current.teamsEmail

    /**
     * Shiftbloom: what share cards and invites link to (docs/SHIFTBLOOM-GROWTH.md), from the
     * content file's links.share, falling back to the website page.
     */
    val SHARE: String get() = ShiftbloomGrowth.shareLink(ContentLibrary.current.shareUrl)

    /** Google Play's page for entering a promo code. */
    const val REDEEM = "https://play.google.com/redeem"

    /** Google Play's subscription page for this app's subscription. */
    fun manageSubscription(packageName: String, productId: String): String =
        "https://play.google.com/store/account/subscriptions?sku=$productId&package=$packageName"

    /**
     * Where opted-in anonymous weekly summaries would be sent. While this is
     * null nothing is ever uploaded, whatever the user's setting. The app's
     * INTERNET permission is used only to download public content updates
     * (and by Google Play); no code sends check-ins anywhere.
     */
    val insightsEndpoint: String? = null
}
