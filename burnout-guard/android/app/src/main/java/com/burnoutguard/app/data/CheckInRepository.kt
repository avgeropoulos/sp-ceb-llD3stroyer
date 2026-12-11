package com.burnoutguard.app.data

import androidx.room.withTransaction
import com.burnoutguard.core.BodySignal
import com.burnoutguard.core.CheckIn
import com.burnoutguard.core.DailyNudge
import com.burnoutguard.core.DataExport
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.Nudge
import com.burnoutguard.core.NudgeAction
import com.burnoutguard.core.NudgeEngine
import com.burnoutguard.core.NurseMapRecord
import com.burnoutguard.core.GoodThingsRecord
import com.burnoutguard.core.NurseToolsRecord
import com.burnoutguard.core.ShiftRoster
import com.burnoutguard.core.ShiftSleepSettings
import com.burnoutguard.core.ShiftLength
import com.burnoutguard.core.ShiftType
import com.burnoutguard.core.StoredData
import com.burnoutguard.core.TrendAnalyzer
import java.time.Instant
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/**
 * Everything the app stores about the user, in a Room database on this phone.
 * Nothing here is ever sent anywhere.
 */
class CheckInRepository(private val db: BurnoutGuardDatabase) {

    fun observeCheckIns(): Flow<List<CheckIn>> =
        db.checkIns().observeAll().map { rows -> rows.mapNotNull { it.toCore() } }

    fun observeNudge(day: DayKey): Flow<Nudge?> =
        db.nudges().observeOn(day.toString()).map { it?.toCore() }

    fun observeBreathingDays(): Flow<List<DayKey>> =
        db.breathing().observeAll().map { rows -> rows.mapNotNull { DayKey.parse(it.day) } }

    suspend fun checkIns(): List<CheckIn> = db.checkIns().all().mapNotNull { it.toCore() }

    /** Saves [checkIn], replacing any check-in already saved for the same day. */
    suspend fun saveCheckIn(checkIn: CheckIn) {
        db.checkIns().upsert(checkIn.toEntity())
    }

    suspend fun nudgeOn(day: DayKey): Nudge? = db.nudges().on(day.toString())?.toCore()

    /**
     * Records [nudge] as the one shown on [day] unless that day already has one.
     * Returns the nudge that is now stored for the day.
     */
    suspend fun setNudgeIfAbsent(nudge: Nudge, day: DayKey): Nudge {
        db.nudges().insertIfAbsent(nudge.toEntity(day))
        return nudgeOn(day) ?: nudge
    }

    /** IDs of nudges shown in the [days] days before [before] (not [before] itself). */
    suspend fun recentNudgeIds(before: DayKey, days: Int = 3): List<String> =
        storedData().recentNudgeIds(before, days)

    /**
     * Saves today's check-in and, the first time on [today], picks the day's one
     * nudge from the fresh trend report, avoiding nudges shown in the 3 days
     * before. Editing today's answers keeps the nudge already shown.
     * Same rules as the iOS AppModel.saveCheckIn.
     */
    suspend fun saveCheckInAndPickNudge(checkIn: CheckIn, today: DayKey): Nudge = db.withTransaction {
        saveCheckIn(checkIn)
        nudgeOn(today) ?: run {
            val fresh = TrendAnalyzer.report(checkIns(), today)
            val nudge = NudgeEngine.nudge(fresh, recentNudgeIds(before = today))
            setNudgeIfAbsent(nudge, today)
        }
    }

    /** Notes that the user finished all six breaths on [day]. Once per day. */
    suspend fun recordBreathingSession(day: DayKey) {
        db.breathing().insert(BreathingDayEntity(day.toString()))
    }

    suspend fun deleteAll() {
        db.withTransaction {
            db.checkIns().deleteAll()
            db.nudges().deleteAll()
            db.breathing().deleteAll()
        }
    }

    suspend fun storedData(): StoredData = StoredData(
        checkIns = checkIns(),
        nudges = db.nudges().all().mapNotNull { row ->
            val day = DayKey.parse(row.day) ?: return@mapNotNull null
            DailyNudge(day, row.toCore())
        },
        breathingDays = db.breathing().all().mapNotNull { DayKey.parse(it.day) },
    )

    /** The same JSON shape as the iOS export, plus the burnout map and the shift sleep planner in Shiftbloom. */
    suspend fun exportJson(
        nurseMap: NurseMapRecord = NurseMapRecord(),
        shiftSleep: ShiftSleepSettings? = null,
        myShifts: ShiftRoster = ShiftRoster(),
        goodThings: GoodThingsRecord = GoodThingsRecord(),
        nurseTools: NurseToolsRecord = NurseToolsRecord(),
        seenMilestones: List<String> = emptyList(),
        careEvents: List<com.burnoutguard.core.CareEvent> = emptyList(),
        timeOff: List<com.burnoutguard.core.TimeOffRange> = emptyList(),
        simpleMode: Boolean = false,
        access: com.burnoutguard.core.StoredAccess? = null,
    ): String = DataExport.toJson(
        storedData().copy(
            nurseMap = nurseMap, shiftSleep = shiftSleep, myShifts = myShifts, goodThings = goodThings, nurseTools = nurseTools,
            seenMilestones = seenMilestones, careEvents = careEvents, timeOff = timeOff, simpleMode = simpleMode, access = access,
        ),
    )
}

internal fun CheckIn.toEntity(): CheckInEntity = CheckInEntity(
    day = day.toString(),
    sleep = sleep,
    energy = energy,
    mood = mood,
    bodySignals = bodySignals.sorted().joinToString(",") { it.rawValue },
    hadDowntime = hadDowntime,
    recordedAt = recordedAt.toEpochMilli(),
    tookLunchBreak = tookLunchBreak,
    shift = shift?.rawValue,
    shiftLength = shiftLength?.rawValue,
    stayedLate = stayedLate,
)

internal fun CheckInEntity.toCore(): CheckIn? {
    val key = DayKey.parse(day) ?: return null
    return CheckIn(
        day = key,
        sleep = sleep,
        energy = energy,
        mood = mood,
        bodySignals = bodySignals.split(',').filter { it.isNotBlank() }.mapNotNull(BodySignal::fromRawValue).toSet(),
        hadDowntime = hadDowntime,
        recordedAt = Instant.ofEpochMilli(recordedAt),
        tookLunchBreak = tookLunchBreak,
        shift = ShiftType.fromRawValue(shift),
        shiftLength = ShiftLength.fromRawValue(shiftLength),
        stayedLate = stayedLate,
    )
}

internal fun Nudge.toEntity(day: DayKey): DailyNudgeEntity = DailyNudgeEntity(
    day = day.toString(),
    nudgeId = id,
    title = title,
    body = body,
    reason = reason,
    action = action.rawValue,
    showsSupport = showsSupport,
)

internal fun DailyNudgeEntity.toCore(): Nudge = Nudge(
    id = nudgeId,
    title = title,
    body = body,
    reason = reason,
    action = NudgeAction.fromRawValue(action) ?: NudgeAction.NONE,
    showsSupport = showsSupport,
)
