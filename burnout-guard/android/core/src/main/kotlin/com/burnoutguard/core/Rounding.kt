package com.burnoutguard.core

import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.withSign

/**
 * Rounds to the nearest whole number, with halves going away from zero
 * (2.5 becomes 3, -2.5 becomes -3). This is what Swift's `rounded()` does.
 *
 * Kotlin's own `round()` sends halves to the nearest even number (2.5 becomes
 * 2), which would make scores differ between the iOS and Android apps.
 */
internal fun roundHalfAwayFromZero(value: Double): Double {
    if (value.isNaN() || value.isInfinite()) return value
    val magnitude = abs(value)
    // From 2^52 upwards every double is already a whole number.
    if (magnitude >= 4_503_599_627_370_496.0) return value
    val whole = floor(magnitude)
    // The fractional part of a double is exact, so this comparison is too.
    val rounded = if (magnitude - whole >= 0.5) whole + 1 else whole
    return rounded.withSign(value)
}
