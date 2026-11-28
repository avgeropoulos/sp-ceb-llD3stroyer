package com.burnoutguard.core

/**
 * EDIT ME: everything the app says about the physician founder lives here.
 * The text below is placeholder copy. Replace it with the founder's real
 * name, credentials and story before shipping, and have the founder approve
 * every article that carries their byline.
 *
 * The iOS app has the same text in Sources/BurnoutGuardCore/FounderProfile.swift.
 * Change both together.
 */
object FounderProfile {
    const val NAME = "Dr. Founder Name"
    const val CREDENTIALS = "MD, Internal Medicine"

    val byline: String get() = "$NAME, $CREDENTIALS"

    data class StoryScreen(val title: String, val paragraphs: List<String>)

    /** Shown as onboarding screens 2 and 3. */
    val story: List<StoryScreen> = listOf(
        StoryScreen(
            title = "Built by a physician who has been there",
            paragraphs = listOf(
                "I'm an internal medicine physician. For years I told patients to rest, while running on four hours of sleep and skipped lunches myself.",
                "I didn't notice how depleted I was until it had been building for months. Looking back, the signs were small and daily, and easy to explain away one at a time.",
            ),
        ),
        StoryScreen(
            title = "Why Burnout Guard exists",
            paragraphs = listOf(
                "I wanted something simple: a one-minute morning check-in that notices the slow drift I couldn't see in myself, and says so kindly.",
                "Burnout Guard doesn't diagnose or treat anything. It helps you see your own patterns and nudges you toward a pause before you need one badly.",
            ),
        ),
    )
}
