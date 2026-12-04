package com.burnoutguard.app.nurse

import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.screens.todayIllustration
import com.burnoutguard.core.ShiftType
import org.junit.Assert.assertEquals
import org.junit.Test

/** Which header art Today shows in Nurse Burnout Guard. */
class NurseIllustrationTest {
    @Test
    fun nightShiftArtAfterANightShiftAtAnyHour() {
        for (hour in 0..23) assertEquals(Illustration.NIGHT_SHIFT, todayIllustration(ShiftType.NIGHT, hour))
    }

    @Test
    fun otherwiseTheHourDecides() {
        for (shift in listOf(null, ShiftType.OFF, ShiftType.DAY, ShiftType.EVENING)) {
            for (hour in 7..18) assertEquals(Illustration.WELCOME, todayIllustration(shift, hour))
            for (hour in listOf(19, 22, 23, 0, 3, 6)) assertEquals(Illustration.NIGHT_SHIFT, todayIllustration(shift, hour))
        }
    }
}
