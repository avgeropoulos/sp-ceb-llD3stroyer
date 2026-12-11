package com.burnoutguard.app.ui

import com.burnoutguard.core.AccessState

/** What the app's root (AppRoot in BurnoutGuardApp.kt) shows. */
enum class RootRoute { LOADING, ONBOARDING, MAIN_TABS, FREE_HARD_SHIFT, SNAPSHOT, FIRST_CHECK_IN, YOUR_SHIFTBLOOM, PAYWALL }

/** The snapshot step that means it is finished (skipped, or "Not now"). */
const val SNAPSHOT_DONE = "done"

/** What the root decides on. Burnout Guard only reads the first eight. */
data class RootFacts(
    val nurse: Boolean,
    val settingsLoaded: Boolean,
    val checkInsLoaded: Boolean,
    val hasOnboarded: Boolean,
    val billingLoading: Boolean,
    /** Burnout Guard: Google Play (or the debug switch) says yes. */
    val subscribed: Boolean,
    /** The free first look after the first check-in. */
    val firstCheckInGrace: Boolean,
    val hasCheckIns: Boolean,
    /** Shiftbloom (docs/SHIFTBLOOM-TRUST.md 0.2): the access state, null until it is known. */
    val access: AccessState? = null,
    /** Shiftbloom: "After a hard shift" opened from the paywall. */
    val freeHardShift: Boolean = false,
    val mapLoaded: Boolean = false,
    val mapHasResult: Boolean = false,
    val snapshotSkipped: Boolean = false,
    /** The snapshot page on screen: null before it starts, [SNAPSHOT_DONE] once finished. */
    val snapshotStep: String? = null,
) {
    /** The paid features are open: Shiftbloom's access state, or Google Play in Burnout Guard. */
    val hasAccess: Boolean get() = if (nurse) access?.hasAccess == true else subscribed
}

/**
 * The root's route, first match wins. Shiftbloom never shows a bare paywall (SB-04): with no
 * access and a first check-in done, it is Your Shiftbloom, whatever the reason (trial ended,
 * lapsed, never subscribed or offline past the 72-hour grace).
 */
fun rootRoute(f: RootFacts): RootRoute = when {
    !f.settingsLoaded || !f.checkInsLoaded -> RootRoute.LOADING
    !f.hasOnboarded -> RootRoute.ONBOARDING
    f.billingLoading -> RootRoute.LOADING
    f.nurse && f.access == null -> RootRoute.LOADING
    f.hasAccess || f.firstCheckInGrace -> RootRoute.MAIN_TABS
    f.nurse && f.freeHardShift -> RootRoute.FREE_HARD_SHIFT
    f.nurse && !f.mapLoaded -> RootRoute.LOADING
    // No access and no map result yet: the snapshot intro, once.
    f.nurse && f.snapshotStep != SNAPSHOT_DONE && (f.snapshotStep != null || (!f.mapHasResult && !f.snapshotSkipped)) -> RootRoute.SNAPSHOT
    !f.hasCheckIns -> RootRoute.FIRST_CHECK_IN
    f.nurse -> RootRoute.YOUR_SHIFTBLOOM
    else -> RootRoute.PAYWALL
}

/**
 * Your Shiftbloom's pages as a stack in one saveable string (pages separated by new lines; empty
 * is the home), so Back from a page returns to the one that opened it.
 */
object FreePages {
    const val CHECK_IN = "check-in"
    const val HARD_SHIFT = "hard-shift"
    const val GOOD_THINGS = "good-things"
    const val SHIFTS = "shifts"
    const val LICENSES = "licenses"
    const val HISTORY = "history"
    const val MAP_RESULTS = "map-results"
    const val SETTINGS = "settings"
    const val TIME_OFF = "time-off"
    const val STORY = "story"
    const val PLANS = "plans"
    private const val SOURCES = "sources:"
    private const val ALERT_SOURCES = "alert-sources:"
    private const val LICENSE = "license:"

    /** Every source, opened at [focus] ("a,b" for just those). */
    fun sources(focus: String? = null): String = SOURCES + focus.orEmpty()

    /** One My shifts alert's sources, as a list. */
    fun alertSources(ids: List<String>): String = ALERT_SOURCES + ids.joinToString(",")

    /** One license's detail, read-only. */
    fun license(id: String): String = LICENSE + id

    /** The focus of a [sources] page ("" for none), else null. */
    fun sourcesFocus(page: String?): String? = page?.takeIf { it.startsWith(SOURCES) }?.removePrefix(SOURCES)

    fun alertSourceIds(page: String?): List<String>? =
        page?.takeIf { it.startsWith(ALERT_SOURCES) }?.removePrefix(ALERT_SOURCES)?.split(',')?.filter { it.isNotBlank() }

    fun licenseId(page: String?): String? = page?.takeIf { it.startsWith(LICENSE) }?.removePrefix(LICENSE)

    /** The page on screen, or null for the home. */
    fun top(stack: String): String? = stack.substringAfterLast('\n').takeIf { it.isNotEmpty() }

    fun open(stack: String, page: String): String = if (stack.isEmpty()) page else "$stack\n$page"

    /** Back one page (the home stays the home). */
    fun back(stack: String): String = if ('\n' in stack) stack.substringBeforeLast('\n') else ""

    /** Swaps the page on screen for [page] (the check-in going on to After a hard shift). */
    fun replace(stack: String, page: String): String = open(back(stack), page)
}
