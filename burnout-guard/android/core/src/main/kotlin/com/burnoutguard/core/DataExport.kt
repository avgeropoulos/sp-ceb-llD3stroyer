package com.burnoutguard.core

import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

/** The one nudge that was shown on a given day. */
data class DailyNudge(val day: DayKey, val nudge: Nudge)

/**
 * Everything the app keeps about a user: their check-ins and the nudge shown
 * each day. This is a plain value held in memory. Saving it on the phone is
 * the app's job, not core's.
 *
 * The functions below spell out the rules the iOS app's store follows, so the
 * Android store can follow the same ones: one check-in per day, one nudge per
 * day, both kept oldest first.
 */
data class StoredData(
    val version: Int = 1,
    val checkIns: List<CheckIn> = emptyList(),
    val nudges: List<DailyNudge> = emptyList(),
    /** Days on which the user finished the breathing exercise. */
    val breathingDays: List<DayKey> = emptyList(),
    /** Shiftbloom's burnout map: the profile and recent results. Empty in Burnout Guard. */
    val nurseMap: NurseMapRecord = NurseMapRecord(),
    /** Shiftbloom's shift sleep planner: the last inputs and reminder switches. Null until it is used. */
    val shiftSleep: ShiftSleepSettings? = null,
    /** Shiftbloom's "My shifts": the roster and its reminder switch. Empty in Burnout Guard. */
    val myShifts: ShiftRoster = ShiftRoster(),
    /** Shiftbloom's "Three good things": the entries and the evening reminder. Empty in Burnout Guard. */
    val goodThings: GoodThingsRecord = GoodThingsRecord(),
    /** Shiftbloom's nurse tools: pay settings, credentials, CE entries and hard-shift entries. Empty in Burnout Guard. */
    val nurseTools: NurseToolsRecord = NurseToolsRecord(),
    /** Shiftbloom's milestones already announced on Today (docs/NURSE-CALENDAR.md part 3), in the order first seen. */
    val seenMilestones: List<String> = emptyList(),
    /** Shiftbloom's care points log (docs/NURSE-PROGRESS.md §1): one row per action. */
    val careEvents: List<CareEvent> = emptyList(),
    /** Shiftbloom's Time off ranges (docs/SHIFTBLOOM-TRUST.md SB-10). */
    val timeOff: List<TimeOffRange> = emptyList(),
    /** Shiftbloom's Simple mode switch (SB-10); written only when on. */
    val simpleMode: Boolean = false,
    /** Shiftbloom's stored access facts (SB-04): written only once there are any. */
    val access: StoredAccess? = null,
) {
    /** Adds the check-in, replacing any existing one for the same day. */
    fun saving(checkIn: CheckIn): StoredData =
        copy(checkIns = (checkIns.filter { it.day != checkIn.day } + checkIn).sortedBy { it.day })

    /** Records [nudge] as the one shown on [day], replacing any earlier one for that day. */
    fun settingNudge(nudge: Nudge, day: DayKey): StoredData =
        copy(nudges = (nudges.filter { it.day != day } + DailyNudge(day, nudge)).sortedBy { it.day })

    /** The nudge shown on [day], if there was one. */
    fun nudgeOn(day: DayKey): Nudge? = nudges.firstOrNull { it.day == day }?.nudge

    /** IDs of nudges shown in the [days] days before [day]. [day] itself is not included. */
    fun recentNudgeIds(before: DayKey, days: Int = 3): List<String> =
        nudges.filter { before.daysSince(it.day) in 1..days }.map { it.nudge.id }
}

/** What Shiftbloom keeps about access (docs/SHIFTBLOOM-TRUST.md 0.2), on the phone only. */
data class StoredAccess(val everHadAccess: Boolean, val lastAccessWasTrial: Boolean, val lastAccessConfirmedAt: java.time.Instant?) {
    fun toValue(): Map<String, Any> = buildMap {
        put("everHadAccess", everHadAccess)
        put("lastAccessWasTrial", lastAccessWasTrial)
        lastAccessConfirmedAt?.let { put("lastAccessConfirmedAt", DateTimeFormatter.ISO_INSTANT.format(it.truncatedTo(ChronoUnit.SECONDS))) }
    }
}

/** The user's full data as JSON, for the "Export my data" option. */
object DataExport {

    /**
     * Same shape as the iOS export:
     *
     *     {"version":1,"checkIns":[...],"nudges":[...],"breathingDays":[...]}
     *
     * Each check-in has `bodySignals`, `day` ("yyyy-MM-dd"), `energy`,
     * `hadDowntime`, `mood`, `recordedAt` (ISO-8601, UTC, whole seconds) and
     * `sleep`, plus `tookLunchBreak` when the user answered it. Each nudge entry has `day` and `nudge`, and the nudge has
     * `action`, `body`, `id`, `reason`, `showsSupport` and `title`.
     *
     * Check-ins and nudges are written oldest first and keys in alphabetical
     * order, so the same data always gives the same text. An empty list is
     * written as `[]`.
     *
     * Shiftbloom adds `nurseMap` once the burnout map has been used:
     * `{"profile":{...},"results":[{"cbiScore","date","level","likelihood","percentile"},...]}`
     * (see [NurseMapRecord.toValue]). Without it the export is exactly as before.
     *
     * It also adds `shiftSleep` once the shift sleep planner has been used:
     * `{"caffeineReminder","commute","end","kind","start","startDay","windDownReminder"}`
     * (see [ShiftSleepSettings.toValue]).
     *
     * And `myShifts` once a shift has been entered (or its reminder switch turned on):
     * `{"remindBeforeEachShift","shifts":[{"date","end","kind","start"},...]}` (see [ShiftRoster.toValue]),
     * and `threeGoodThings` once an entry has been saved (or the evening reminder changed):
     * `{"entries":[{"date","items":[{"what","why"},...]},...],"reminderEnabled","reminderTime"}`
     * (see [GoodThingsRecord.toValue]).
     *
     * The nurse tools (docs/NURSE-TOOLS.md) add, each only when it holds something:
     * `paySettings` (see [PaySettings.toValue], money in cents), `credentials`
     * (`[{"cycleYears","expires","id","name","reminders"(,"ceHoursRequired")},...]`), `ceEntries`
     * (`[{"credentialId","date","hours","id","provider","title"},...]`) and `hardShifts`
     * (`[{"date","feelings","note"},...]`).
     *
     * Milestones (docs/NURSE-CALENDAR.md part 3) add `seenMilestones` (the ids already
     * announced on Today, in the order first seen) once there is one.
     *
     * Care points (docs/NURSE-PROGRESS.md §1) add `careEvents` (`[{"date","kind"},...]`, oldest
     * first) once there is one.
     */
    fun toJson(data: StoredData): String = Json.pretty(
        buildMap {
            put("version", data.version)
            put("checkIns", data.checkIns.sortedBy { it.day }.map(::checkInValue))
            put("nudges", data.nudges.sortedBy { it.day }.map(::dailyNudgeValue))
            put("breathingDays", data.breathingDays.distinct().sorted().map { it.toString() })
            if (!data.nurseMap.isEmpty) put("nurseMap", data.nurseMap.toValue())
            data.shiftSleep?.let { put("shiftSleep", it.toValue()) }
            if (!data.myShifts.isEmpty) put("myShifts", data.myShifts.toValue())
            if (!data.goodThings.isEmpty) put("threeGoodThings", data.goodThings.toValue())
            val tools = data.nurseTools
            tools.paySettings?.let { put("paySettings", it.toValue()) }
            if (tools.credentials.isNotEmpty()) put("credentials", tools.sortedCredentials.map { it.toValue() })
            if (tools.ceEntries.isNotEmpty()) put("ceEntries", tools.ceEntries.sortedBy { it.date }.map { it.toValue() })
            if (tools.hardShifts.isNotEmpty()) put("hardShifts", tools.hardShifts.sortedBy { it.date }.map { it.toValue() })
            if (data.seenMilestones.isNotEmpty()) put("seenMilestones", data.seenMilestones.distinct())
            if (data.careEvents.isNotEmpty()) {
                put(
                    "careEvents",
                    data.careEvents.sortedWith(compareBy<CareEvent> { it.date }.thenBy { it.kind.id })
                        .map { mapOf("date" to it.date.toString(), "kind" to it.kind.id) },
                )
            }
            // Trust release (docs/SHIFTBLOOM-TRUST.md SB-04, SB-10): each only when it holds something.
            if (data.timeOff.isNotEmpty()) put("timeOff", data.timeOff.sortedBy { it.start }.map { it.toValue() })
            if (data.simpleMode) put("simpleMode", true)
            data.access?.let { put("access", it.toValue()) }
        }
    )

    fun toJson(checkIns: List<CheckIn>, nudges: List<DailyNudge>, breathingDays: List<DayKey> = emptyList()): String =
        toJson(StoredData(checkIns = checkIns, nudges = nudges, breathingDays = breathingDays))

    private fun checkInValue(checkIn: CheckIn): Map<String, Any> = buildMap {
        putAll(baseCheckInValue(checkIn))
        checkIn.tookLunchBreak?.let { put("tookLunchBreak", it) }
        checkIn.shift?.let { put("shift", it.rawValue) }
        checkIn.shiftLength?.let { put("shiftLength", it.rawValue) }
        checkIn.stayedLate?.let { put("stayedLate", it) }
    }

    private fun baseCheckInValue(checkIn: CheckIn): Map<String, Any> = mapOf(
        "day" to checkIn.day.toString(),
        "sleep" to checkIn.sleep,
        "energy" to checkIn.energy,
        "mood" to checkIn.mood,
        "bodySignals" to checkIn.bodySignals.sorted().map { it.rawValue },
        "hadDowntime" to checkIn.hadDowntime,
        "recordedAt" to DateTimeFormatter.ISO_INSTANT.format(checkIn.recordedAt.truncatedTo(ChronoUnit.SECONDS)),
    )

    private fun dailyNudgeValue(entry: DailyNudge): Map<String, Any> = mapOf(
        "day" to entry.day.toString(),
        "nudge" to mapOf(
            "id" to entry.nudge.id,
            "title" to entry.nudge.title,
            "body" to entry.nudge.body,
            "reason" to entry.nudge.reason,
            "action" to entry.nudge.action.rawValue,
            "showsSupport" to entry.nudge.showsSupport,
        ),
    )
}
