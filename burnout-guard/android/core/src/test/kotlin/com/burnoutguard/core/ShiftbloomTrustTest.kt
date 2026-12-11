package com.burnoutguard.core

import java.time.Duration
import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/SHIFTBLOOM-TRUST.md section 0: the shared trust pieces. The iOS twin is ShiftbloomTrustTests.swift. */
class ShiftbloomTrustTest {
    // 0.1 The always-free list

    @Test
    fun theFreeListIsInOrderAndTheLineIsBuiltFromIt() {
        assertEquals(
            listOf("checkIn", "hardShift", "goodThings", "roster", "licenses", "history", "settings", "exportDelete"),
            ShiftbloomFree.features.map { it.id },
        )
        assertEquals(
            "Always free in Shiftbloom: the daily check-in, After a hard shift, Three good things, your roster, " +
                "your license list, your history, Settings, and export and delete.",
            ShiftbloomFree.ALWAYS_FREE_LINE,
        )
    }

    // 0.2 Access state

    private val now: Instant = Instant.parse("2026-12-11T12:00:00Z")

    private fun resolve(
        entitlement: Boolean?,
        ever: Boolean = false,
        wasTrial: Boolean = false,
        confirmed: Instant? = null,
        currentIsTrial: Boolean = false,
        debug: Boolean = false,
    ) = AccessState.resolve(entitlement, ever, wasTrial, confirmed, now, currentIsTrial, debug)

    @Test
    fun accessStateTruthTable() {
        assertEquals(AccessState.ACTIVE, resolve(true, ever = true))
        assertEquals(AccessState.TRIAL, resolve(true, ever = true, wasTrial = true, currentIsTrial = true))
        assertEquals(AccessState.TRIAL_ENDED, resolve(false, ever = true, wasTrial = true))
        assertEquals(AccessState.LAPSED, resolve(false, ever = true, wasTrial = false))
        assertEquals(AccessState.NEVER_SUBSCRIBED, resolve(false))
        // Offline within 72 hours stays active; after it, offline; with no history, offline.
        assertEquals(AccessState.ACTIVE, resolve(null, ever = true, confirmed = now.minus(Duration.ofHours(10))))
        assertEquals(AccessState.ACTIVE, resolve(null, ever = true, confirmed = now.minus(Duration.ofHours(72))))
        assertEquals(AccessState.OFFLINE, resolve(null, ever = true, confirmed = now.minus(Duration.ofHours(80))))
        assertEquals(AccessState.OFFLINE, resolve(null))
        // Debug bypass counts as active, whatever the store says.
        assertEquals(AccessState.ACTIVE, resolve(false, debug = true))
        assertEquals(AccessState.ACTIVE, resolve(null, debug = true))
        assertTrue(AccessState.TRIAL.hasAccess)
        assertFalse(AccessState.OFFLINE.hasAccess)
    }

    // 0.3 and 0.4 Roster state and the move rule. The same table as ShiftbloomTrustTests.swift.

    private fun night(day: Int) = ScheduledShift(day, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60, commute = 30)
    private fun dayShift(day: Int) = ScheduledShift(day, ShiftSleepKind.DAY, 7 * 60, 19 * 60, commute = 30)
    private fun at(hour: Int, minute: Int = 0, day: Int = 0) = day * 1440 + hour * 60 + minute

    private fun checkEveryMinute(result: ShiftScheduleResult) {
        val busy = FirstWeek.busyStretches(result)
        for (m in -1440 until 3 * 1440 step 15) {
            val state = RosterState.at(result, m)
            assertEquals("minute $m", busy.any { it.covers(m) }, state != RosterState.OFF)
        }
    }

    @Test
    fun aNightShiftIsWorkingThenSleepingThenOff() {
        // Night 19:00 to 07:00 with a 30-minute commute: sleep 08:00 to 15:00 the next day.
        val result = ShiftSchedule.schedule(listOf(night(0)))
        val plan = result.shifts.single().plan
        assertEquals(at(8, day = 1), plan.sleepStart)
        assertEquals(at(15, day = 1), plan.sleepEnd)
        assertEquals(RosterState.WORKING, RosterState.at(result, at(22)))
        assertEquals(RosterState.SLEEPING, RosterState.at(result, at(10, day = 1)))
        assertEquals(RosterState.OFF, RosterState.at(result, at(16, 30, day = 1)))
        // A 13:00 check-in reminder the next day moves to 16:00 (1 hour after the sleep window).
        assertEquals(at(16, day = 1), QuietReminders.fireMinute(13 * 60, 1, result))
        checkEveryMinute(result)
    }

    @Test
    fun aDayShiftIsWorkingAndItsEveningReminderFollowsTheRule() {
        // Day 07:00 to 19:00 with sleep the night before (22:30 to 05:30).
        val result = ShiftSchedule.schedule(listOf(dayShift(0)))
        assertEquals(RosterState.WORKING, RosterState.at(result, at(12)))
        assertEquals(RosterState.SLEEPING, RosterState.at(result, at(2)))
        // The stretch ends when the shift does (19:00), so a 19:00 streak reminder keeps its time;
        // an 18:00 one is covered and moves to 20:00.
        assertEquals(FirstWeek.eveningReminderMinute(19 * 60, 0, FirstWeek.busyStretches(result)), QuietReminders.fireMinute(19 * 60, 0, result))
        assertEquals(at(19), QuietReminders.fireMinute(19 * 60, 0, result))
        assertEquals(at(20), QuietReminders.fireMinute(18 * 60, 0, result))
        checkEveryMinute(result)
    }

    @Test
    fun aStretchEndingAt2230SkipsA1900Reminder() {
        // 23:30 is past 23:00, so the reminder skips that day.
        assertNull(QuietReminders.fireMinute(19 * 60, 0, listOf(BusyStretch(at(15), at(22, 30)))))
    }

    @Test
    fun noRosterIsOffAndKeepsTimes() {
        val result = ShiftSchedule.schedule(emptyList())
        assertEquals(RosterState.OFF, RosterState.at(result, at(13)))
        assertEquals(at(13), QuietReminders.fireMinute(13 * 60, 0, result))
        checkEveryMinute(result)
    }

    @Test
    fun aLicenseReminderInsideASleepWindowIsEssential() {
        val result = ShiftSchedule.schedule(listOf(night(-1)))
        // 09:00 today is inside yesterday's night's sleep window.
        assertEquals(RosterState.SLEEPING, RosterState.at(result, at(9)))
        assertEquals(ReminderClass.ESSENTIAL, ReminderClass.valueOf("ESSENTIAL"))
        assertFalse(ReminderClass.ESSENTIAL.movesOnRoster)
        assertFalse(ReminderClass.ESSENTIAL.quietOnTimeOff)
        assertFalse(ReminderClass.USER_TIMED.movesOnRoster)
        assertTrue(ReminderClass.USER_TIMED.quietOnTimeOff)
        assertTrue(ReminderClass.NON_URGENT.movesOnRoster)
        assertTrue(ReminderClass.NON_URGENT.quietOnTimeOff)
        checkEveryMinute(result)
    }

    @Test
    fun aRunOfNightsMatchesTheBusyStretches() {
        checkEveryMinute(ShiftSchedule.schedule(listOf(night(-1), night(0), night(1), dayShift(2))))
    }

    // SB-08 Trial end date

    @Test
    fun theTrialEndsAfterTheOffersFreePeriod() {
        val start = DayKey(2026, 12, 11)
        assertEquals(DayKey(2026, 12, 18), TrialOffer.endDay(start, "P7D"))
        assertEquals(DayKey(2026, 12, 18), TrialOffer.endDay(start, "P1W"))
        assertEquals(DayKey(2026, 12, 14), TrialOffer.endDay(start, "P3D"))
        assertEquals(DayKey(2027, 2, 28), TrialOffer.endDay(DayKey(2027, 1, 31), "P1M"))
        assertEquals(DayKey(2028, 2, 29), TrialOffer.endDay(DayKey(2028, 1, 31), "P1M"))
        assertEquals(DayKey(2027, 12, 11), TrialOffer.endDay(start, "P1Y"))
        assertNull(TrialOffer.endDay(start, "seven days"))
        assertNull(TrialOffer.endDay(start, null))
        assertNull(TrialOffer.endDay(start, "P0D"))
        assertEquals(DayKey(2026, 12, 16), TrialOffer.reminderDay(start, DayKey(2026, 12, 18)))
    }

    // SB-01 Names and the saved-credential rename

    @Test
    fun joinNames() {
        assertEquals("Kubo et al., 2022", ShiftbloomTrust.joinNames(listOf("Kubo et al., 2022")))
        assertEquals("Kubo et al., 2022 and Ruggiero, 2014", ShiftbloomTrust.joinNames(listOf("Kubo et al., 2022", "Ruggiero, 2014")))
        assertEquals("A, B and C", ShiftbloomTrust.joinNames(listOf("A", "B", "C")))
    }

    @Test
    fun onlyExactBritishLicenseNamesAreRenamed() {
        assertEquals("RN license", ShiftbloomTrust.usCredentialName("RN licence"))
        assertEquals("LPN/LVN license", ShiftbloomTrust.usCredentialName("LPN/LVN licence"))
        assertEquals("RN Licence notes", ShiftbloomTrust.usCredentialName("RN Licence notes"))
        assertEquals("BLS", ShiftbloomTrust.usCredentialName("BLS"))
        assertEquals(listOf("RN license", "LPN/LVN license"), Credential.QUICK_PICKS.take(2))
    }

    // SB-10 Time off ranges

    @Test
    fun timeOffRangesIncludeBothEnds() {
        val r = TimeOffRange(DayKey(2026, 12, 20), DayKey(2027, 1, 10))
        assertTrue(r.contains(DayKey(2026, 12, 20)))
        assertTrue(r.contains(DayKey(2027, 1, 10)))
        assertFalse(r.contains(DayKey(2027, 1, 11)))
        assertEquals(r, TimeOffRange.fromValue(r.toValue()))
        assertNull(TimeOffRange.fromValue(mapOf("start" to "2027-01-10", "end" to "2026-12-20")))
    }

    // SB-15 The 1-minute reset

    @Test
    fun aOneMinuteResetAddsExactlyOneSessionEvent() {
        val day = DayKey(2026, 12, 11)
        val reward = NurseProgress.reward(emptyList(), CareEvent(day, CareKind.SESSION), day, 20, null, 1)!!
        assertEquals(10, reward.points)
        // The cap of 2 a day: a third adds nothing.
        val two = listOf(CareEvent(day, CareKind.SESSION), CareEvent(day, CareKind.SESSION))
        assertNull(NurseProgress.reward(two, CareEvent(day, CareKind.SESSION), day, 20, null, 1))
    }
}
