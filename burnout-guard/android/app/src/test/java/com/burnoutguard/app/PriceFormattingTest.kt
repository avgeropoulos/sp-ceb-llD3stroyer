package com.burnoutguard.app

import com.burnoutguard.app.billing.perMonth
import com.burnoutguard.app.ui.directShareText
import com.burnoutguard.app.ui.roundHalfAway
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

class PriceFormattingTest {
    @Test
    fun yearlyPriceAsAMonthlyPrice() {
        assertEquals("$8.25", perMonth(99_000_000L, "USD", Locale.US))
        assertEquals("¥1,000", perMonth(12_000_000_000L, "JPY", Locale.JAPAN)?.replace('￥', '¥'))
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
