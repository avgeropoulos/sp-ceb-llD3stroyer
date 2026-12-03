package com.burnoutguard.app

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.data.BurnoutGuardDatabase
import com.burnoutguard.app.data.CheckInRepository
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import java.time.Instant
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CheckInRepositoryTest {
    private lateinit var db: BurnoutGuardDatabase
    private lateinit var repository: CheckInRepository
    private val today = DayKey(2026, 11, 28)

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        db = Room.inMemoryDatabaseBuilder(context, BurnoutGuardDatabase::class.java).allowMainThreadQueries().build()
        repository = CheckInRepository(db)
    }

    @After
    fun tearDown() = db.close()

    private fun checkIn(day: DayKey, sleep: Int = 3, lunch: Boolean? = null, downtime: Boolean = true) = CheckIn(
        day = day, sleep = sleep, energy = 3, mood = 3,
        bodySignals = setOf(BodySignal.HEADACHE, BodySignal.TENSION),
        hadDowntime = downtime,
        recordedAt = Instant.parse("2026-11-28T07:31:00Z"),
        tookLunchBreak = lunch,
    )

    private fun nudge(id: String) = Nudge(id, "Title $id", "Body", "Reason", NudgeAction.BREATHING, showsSupport = true)

    @Test
    fun savingTheSameDayReplacesTheEarlierCheckIn() = runTest {
        repository.saveCheckIn(checkIn(today, sleep = 2, lunch = true))
        repository.saveCheckIn(checkIn(today, sleep = 5, lunch = false))
        repository.saveCheckIn(checkIn(today.adding(-1), sleep = 4))

        val saved = repository.observeCheckIns().first()
        assertEquals(listOf(today.adding(-1), today), saved.map { it.day })
        assertEquals(5, saved.last().sleep)
        assertEquals(false, saved.last().tookLunchBreak)
        assertNull(saved.first().tookLunchBreak)
        assertEquals(setOf(BodySignal.HEADACHE, BodySignal.TENSION), saved.last().bodySignals)
    }

    @Test
    fun roundTripsEveryField() = runTest {
        val original = checkIn(today, lunch = true)
        repository.saveCheckIn(original)
        assertEquals(original, repository.checkIns().single())
    }

    @Test
    fun oneNudgePerDaySurvivesEditingTodaysAnswers() = runTest {
        val first = repository.saveCheckInAndPickNudge(checkIn(today, sleep = 5), today)
        // Very different answers would pick a different nudge, but today's stays.
        val second = repository.saveCheckInAndPickNudge(checkIn(today, sleep = 1, downtime = false), today)
        assertEquals(first, second)
        assertEquals(first, repository.nudgeOn(today))
        assertEquals(1, repository.storedData().nudges.size)
    }

    @Test
    fun setNudgeIfAbsentKeepsTheFirstNudge() = runTest {
        repository.setNudgeIfAbsent(nudge("a"), today)
        val kept = repository.setNudgeIfAbsent(nudge("b"), today)
        assertEquals("a", kept.id)
        assertEquals("a", repository.observeNudge(today).first()?.id)
    }

    @Test
    fun recentNudgeIdsCoverOnlyTheThreeDaysBefore() = runTest {
        for (daysAgo in 0..5) repository.setNudgeIfAbsent(nudge("n$daysAgo"), today.adding(-daysAgo))
        assertEquals(listOf("n3", "n2", "n1"), repository.recentNudgeIds(before = today))
    }

    @Test
    fun aNewDayAvoidsRecentNudgesWhenItCan() = runTest {
        val yesterday = today.adding(-1)
        val shown = repository.saveCheckInAndPickNudge(checkIn(yesterday), yesterday)
        val next = repository.saveCheckInAndPickNudge(checkIn(today), today)
        assertNotEquals(shown.id, next.id)
    }

    @Test
    fun breathingLogRecordsEachDayOnce() = runTest {
        repository.recordBreathingSession(today)
        repository.recordBreathingSession(today)
        repository.recordBreathingSession(today.adding(-2))
        assertEquals(listOf(today.adding(-2), today), repository.observeBreathingDays().first())
    }

    @Test
    fun deleteAllRemovesEverything() = runTest {
        repository.saveCheckInAndPickNudge(checkIn(today, lunch = true), today)
        repository.recordBreathingSession(today)
        repository.deleteAll()
        val data = repository.storedData()
        assertTrue(data.checkIns.isEmpty())
        assertTrue(data.nudges.isEmpty())
        assertTrue(data.breathingDays.isEmpty())
        assertNull(repository.observeNudge(today).first())
    }

    @Test
    fun exportIncludesLunchAnswersAndBreathingDays() = runTest {
        repository.saveCheckInAndPickNudge(checkIn(today.adding(-1), lunch = null), today.adding(-1))
        repository.saveCheckInAndPickNudge(checkIn(today, lunch = true), today)
        repository.recordBreathingSession(today)
        repository.recordBreathingSession(today.adding(-3))

        val json = JSONObject(repository.exportJson())
        val checkIns = json.getJSONArray("checkIns")
        assertEquals(2, checkIns.length())
        assertFalse(checkIns.getJSONObject(0).has("tookLunchBreak"))
        assertTrue(checkIns.getJSONObject(1).getBoolean("tookLunchBreak"))
        assertEquals("2026-11-28T07:31:00Z", checkIns.getJSONObject(1).getString("recordedAt"))
        val breathing = json.getJSONArray("breathingDays")
        assertEquals(listOf("2026-11-25", "2026-11-28"), (0 until breathing.length()).map { breathing.getString(it) })
        assertEquals(2, json.getJSONArray("nudges").length())
    }

    @Test
    fun shiftAnswersRoundTripAndAreExported() = runTest {
        val nightShift = checkIn(today, lunch = false).copy(
            shift = ShiftType.NIGHT, shiftLength = ShiftLength.TWELVE_PLUS, stayedLate = true,
        )
        val dayOff = checkIn(today.adding(-1)).copy(shift = ShiftType.OFF)
        repository.saveCheckIn(nightShift)
        repository.saveCheckIn(dayOff)

        val saved = repository.checkIns()
        assertEquals(listOf(dayOff, nightShift), saved)

        val checkIns = JSONObject(repository.exportJson()).getJSONArray("checkIns")
        val off = checkIns.getJSONObject(0)
        assertEquals("off", off.getString("shift"))
        assertFalse(off.has("shiftLength"))
        assertFalse(off.has("stayedLate"))
        val night = checkIns.getJSONObject(1)
        assertEquals("night", night.getString("shift"))
        assertEquals("twelvePlus", night.getString("shiftLength"))
        assertTrue(night.getBoolean("stayedLate"))
        assertFalse(night.getBoolean("tookLunchBreak"))

        repository.deleteAll()
        assertTrue(repository.checkIns().isEmpty())
    }

    @Test
    fun checkInsWithoutShiftAnswersStayEmpty() = runTest {
        repository.saveCheckIn(checkIn(today, lunch = true))
        val saved = repository.checkIns().single()
        assertNull(saved.shift)
        assertNull(saved.shiftLength)
        assertNull(saved.stayedLate)
        val exported = JSONObject(repository.exportJson()).getJSONArray("checkIns").getJSONObject(0)
        assertFalse(exported.has("shift"))
    }
}
