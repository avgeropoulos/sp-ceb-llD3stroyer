package com.burnoutguard.app

import com.burnoutguard.app.billing.perMonth
import com.burnoutguard.app.billing.yearlySavingsPercent
import com.burnoutguard.app.ui.directShareText
import com.burnoutguard.app.ui.roundHalfAway
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PriceFormattingTest {
    @Test
    fun yearlyPriceAsAMonthlyPrice() {
        assertEquals("$8.25", perMonth(99_000_000L, "USD", Locale.US))
        assertEquals("¥1,000", perMonth(12_000_000_000L, "JPY", Locale.JAPAN)?.replace('￥', '¥'))
    }

    @Test
    fun yearlySavingsFromPlayPricesInMicros() {
        // Nurse Burnout Guard: $6.99 a month, $59.99 a year. 100 * (1 - 59.99 / 83.88) = 28.48.
        assertEquals(28, yearlySavingsPercent(monthlyMicros = 6_990_000L, yearlyMicros = 59_990_000L))
        // Burnout Guard's prices: $9.99 and $99. 100 * (1 - 99 / 119.88) = 17.42.
        assertEquals(17, yearlySavingsPercent(monthlyMicros = 9_990_000L, yearlyMicros = 99_000_000L))
        // An exact half rounds away from zero: 100 * (1 - 105 / 120) = 12.5, and -12.5 the other way.
        assertEquals(13, yearlySavingsPercent(monthlyMicros = 10_000_000L, yearlyMicros = 105_000_000L))
        assertEquals(-13, yearlySavingsPercent(monthlyMicros = 10_000_000L, yearlyMicros = 135_000_000L))
        assertNull(yearlySavingsPercent(monthlyMicros = 0L, yearlyMicros = 59_990_000L))
    }

    @Test
    fun roundsHalvesAwayFromZero() {
        assertEquals(3.0, roundHalfAway(2.5), 0.0)
        assertEquals(-3.0, roundHalfAway(-2.5), 0.0)
        assertEquals(2.0, roundHalfAway(2.49), 0.0)
    }

    @Test
    fun directShareHasOneDecimalBelowTen() {
        assertEquals("4.3", directShareText(4.29, Locale.US))
        assertEquals("15", directShareText(15.0, Locale.US))
        assertEquals("10", directShareText(9.96, Locale.US))
    }
}
