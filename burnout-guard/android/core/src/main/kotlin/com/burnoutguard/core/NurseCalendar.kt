package com.burnoutguard.core

import java.nio.charset.StandardCharsets
import java.time.Duration
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Locale

/*
 * Shiftbloom's calendar import and export, and milestones (docs/NURSE-CALENDAR.md).
 * The reference is tools/nurse_calendar_engine.py: NurseCalendar.importEvents and
 * Milestones.milestones must match evidence/golden/nurse_calendar_cases.json exactly (the iOS
 * app replays the same file). The .ics writer and the milestone wording are here too, so they
 * are unit-tested.
 */

// ---------------------------------------------------------------------------------------------
// Import shifts from your calendar
// ---------------------------------------------------------------------------------------------

/** One calendar event, in the phone's local time. The title is shown in the preview and never stored. */
data class CalendarEvent(
    val title: String,
    val start: LocalDateTime,
    val end: LocalDateTime,
    val allDay: Boolean = false,
)

/** Why an event did not become a shift. */
enum class ImportSkipReason(val id: String) {
    ALL_DAY("allDay"),
    TOO_SHORT("tooShort"),
    TOO_LONG("tooLong"),
    /** Before today or after the 14 days: never listed. */
    OUTSIDE_RANGE("outsideRange"),
    /** Another event on that date was used. */
    SAME_DAY("sameDay"),
    /** The date already has a shift in My shifts. */
    ALREADY_SCHEDULED("alreadyScheduled");

    companion object {
        fun fromId(id: String?): ImportSkipReason? = entries.firstOrNull { it.id == id }
    }
}

/** An event that became a shift: times are minutes of the day; an end at or before the start is the next day. */
data class ImportedShift(val date: DayKey, val kind: ShiftSleepKind, val start: Int, val end: Int, val title: String) {
    fun rosterShift(kind: ShiftSleepKind = this.kind): RosterShift = RosterShift(date, kind, start, end)
}

data class SkippedEvent(val title: String, val reason: ImportSkipReason)

data class CalendarImport(val shifts: List<ImportedShift>, val skipped: List<SkippedEvent>) {
    /** The skipped events the preview lists (all but those outside the 14 days). */
    val listedSkipped: List<SkippedEvent> get() = skipped.filter { it.reason != ImportSkipReason.OUTSIDE_RANGE }
}

object NurseCalendar {
    const val MIN_MINUTES = 4 * 60
    const val MAX_MINUTES = 16 * 60
    /** Today and the next 13 days, as on the strip. */
    const val DAYS = ShiftSchedule.HORIZON_DAYS

    /** Day if it starts 04:00 to 10:59, evening 11:00 to 17:59, otherwise night. */
    fun kindForStart(minute: Int): ShiftSleepKind = when (minute) {
        in 4 * 60 until 11 * 60 -> ShiftSleepKind.DAY
        in 11 * 60 until 18 * 60 -> ShiftSleepKind.EVENING
        else -> ShiftSleepKind.NIGHT
    }

    /**
     * Turns the events that start today .. today + [days] - 1 into shifts. Events are taken
     * in (start, end, title) order; the first one on a date wins, and dates in
     * [existingDates] are left alone. Every other event is skipped with its reason.
     */
    fun importEvents(events: List<CalendarEvent>, existingDates: Set<DayKey>, today: DayKey, days: Int = DAYS): CalendarImport {
        val last = today.adding(days - 1)
        val shifts = mutableListOf<ImportedShift>()
        val skipped = mutableListOf<SkippedEvent>()
        val taken = mutableSetOf<DayKey>()
        val sorted = events.sortedWith(compareBy<CalendarEvent> { it.start }.thenBy { it.end }.thenBy { it.title })
        for (e in sorted) {
            if (e.allDay) {
                skipped += SkippedEvent(e.title, ImportSkipReason.ALL_DAY)
                continue
            }
            val minutes = Math.floorDiv(Duration.between(e.start, e.end).seconds, 60L)
            val date = DayKey(e.start.toLocalDate())
            val reason = when {
                date < today || date > last -> ImportSkipReason.OUTSIDE_RANGE
                minutes < MIN_MINUTES -> ImportSkipReason.TOO_SHORT
                minutes > MAX_MINUTES -> ImportSkipReason.TOO_LONG
                date in existingDates -> ImportSkipReason.ALREADY_SCHEDULED
                date in taken -> ImportSkipReason.SAME_DAY
                else -> null
            }
            if (reason != null) {
                skipped += SkippedEvent(e.title, reason)
                continue
            }
            taken += date
            val start = e.start.hour * 60 + e.start.minute
            shifts += ImportedShift(date, kindForStart(start), start, ((start + minutes) % ShiftSleepPlanner.DAY_MINUTES).toInt(), e.title)
        }
        return CalendarImport(shifts, skipped)
    }

    /** The roster with [shifts] added (each on its own date). */
    fun adding(roster: ShiftRoster, shifts: List<RosterShift>): ShiftRoster =
        shifts.fold(roster) { r, s -> r.setting(s.date, s) }
}

// ---------------------------------------------------------------------------------------------
// Add your shifts to your calendar (.ics, RFC 5545)
// ---------------------------------------------------------------------------------------------

object ShiftCalendarFile {
    const val PRODID = "-//Shiftbloom//My shifts//EN"
    const val UID_DOMAIN = "nurseburnoutguard"
    const val FILE_NAME = "my-shifts.ics"
    const val MIME_TYPE = "text/calendar"
    private const val CRLF = "\r\n"
    private const val MAX_OCTETS = 75

    private val local = DateTimeFormatter.ofPattern("yyyyMMdd'T'HHmmss", Locale.ROOT)

    /** "{Kind} shift". */
    fun title(kind: ShiftSleepKind): String = when (kind) {
        ShiftSleepKind.DAY -> "Day shift"
        ShiftSleepKind.EVENING -> "Evening shift"
        ShiftSleepKind.NIGHT -> "Night shift"
    }

    /** "{date}-shift@nurseburnoutguard". */
    fun uid(date: DayKey): String = "$date-shift@$UID_DOMAIN"

    /** "Sleep {start} to {end}. Last caffeine {time}." from the planner, or null when the shift has no plan. */
    fun description(shift: RosterShift, commute: Int, clock: (Int) -> String): String? {
        val plan = ShiftSleepPlanner.plan(shift.kind, shift.start, shift.end, commute) ?: return null
        val caffeine = plan.minute(ShiftSleepItemId.CAFFEINE_CUTOFF) ?: return null
        return "Sleep ${clock(plan.sleepStart)} to ${clock(plan.sleepEnd)}. Last caffeine ${clock(caffeine)}."
    }

    /** The shifts the file holds: the strip's, today and the next 13 days. */
    fun shifts(roster: ShiftRoster, today: DayKey): List<RosterShift> =
        roster.upcoming(today).filter { it.date.daysSince(today) < ShiftSchedule.HORIZON_DAYS }

    /**
     * The calendar file for [shifts]: each event in floating local time (no time zone, so it
     * stays at the same clock time), stamped [now] in UTC. [clock] writes a minute of the day
     * (it may be below 0 or past 1439; only the clock time is written).
     */
    fun write(shifts: List<RosterShift>, commute: Int, now: Instant, clock: (Int) -> String = ::clock12): String {
        val stamp = LocalDateTime.ofInstant(now, ZoneOffset.UTC).format(local) + "Z"
        val lines = buildList {
            add("BEGIN:VCALENDAR")
            add("VERSION:2.0")
            add("PRODID:$PRODID")
            add("CALSCALE:GREGORIAN")
            add("METHOD:PUBLISH")
            for (s in shifts.sortedBy { it.date }) {
                val start = s.date.date.atStartOfDay().plusMinutes(s.start.toLong())
                val end = start.plusMinutes(ShiftSleepPlanner.shiftLength(s.start, s.end).toLong())
                add("BEGIN:VEVENT")
                add("UID:${uid(s.date)}")
                add("DTSTAMP:$stamp")
                add("DTSTART:${start.format(local)}")
                add("DTEND:${end.format(local)}")
                add("SUMMARY:${escape(title(s.kind))}")
                description(s, commute, clock)?.let { add("DESCRIPTION:${escape(it)}") }
                add("TRANSP:OPAQUE")
                add("END:VEVENT")
            }
            add("END:VCALENDAR")
        }
        return lines.joinToString("") { fold(it) + CRLF }
    }

    /** TEXT escaping: backslash, semicolon, comma and new lines. */
    fun escape(text: String): String = buildString {
        var i = 0
        while (i < text.length) {
            when (val c = text[i]) {
                '\\' -> append("\\\\")
                ';' -> append("\\;")
                ',' -> append("\\,")
                '\r' -> {
                    append("\\n")
                    if (i + 1 < text.length && text[i + 1] == '\n') i++
                }
                '\n' -> append("\\n")
                else -> append(c)
            }
            i++
        }
    }

    /** Folds a content line so no line is longer than 75 octets, never splitting a character. */
    fun fold(line: String): String {
        val out = StringBuilder()
        var octets = 0
        var i = 0
        while (i < line.length) {
            val cp = line.codePointAt(i)
            val chars = Character.charCount(cp)
            val size = String(Character.toChars(cp)).toByteArray(StandardCharsets.UTF_8).size
            // A continuation line starts with one space, which counts towards its 75.
            if (octets + size > MAX_OCTETS) {
                out.append(CRLF).append(' ')
                octets = 1
            }
            out.appendCodePoint(cp)
            octets += size
            i += chars
        }
        return out.toString()
    }

    /** "7:00 PM": a minute of the day on a 12-hour clock. */
    fun clock12(minute: Int): String {
        val m = Math.floorMod(minute, ShiftSleepPlanner.DAY_MINUTES)
        val h = m / 60
        val hour12 = if (h % 12 == 0) 12 else h % 12
        return String.format(Locale.ROOT, "%d:%02d %s", hour12, m % 60, if (h < 12) "AM" else "PM")
    }
}

// ---------------------------------------------------------------------------------------------
// Milestones
// ---------------------------------------------------------------------------------------------

/** What milestones are measured on. */
enum class MilestoneMetric { CHECK_INS, BEST_STREAK, MAP_RESULTS, MAP_DROP, GOOD_THINGS, SESSION_DAYS, PLANNED_SHIFTS, HARD_SHIFTS }

/** The milestones, in table order (docs/NURSE-CALENDAR.md part 3). */
enum class Milestone(val id: String, val metric: MilestoneMetric, val threshold: Int, val badge: String, val line: String) {
    FIRST_CHECK_IN("firstCheckIn", MilestoneMetric.CHECK_INS, 1, "First check-in", "You started. That's the hardest part."),
    CHECK_INS_7("checkIns7", MilestoneMetric.CHECK_INS, 7, "7 check-ins", "A week of noticing how you are."),
    CHECK_INS_30("checkIns30", MilestoneMetric.CHECK_INS, 30, "30 check-ins", "A real habit now."),
    CHECK_INS_100("checkIns100", MilestoneMetric.CHECK_INS, 100, "100 check-ins", "100 days of looking after yourself."),
    STREAK_7("streak7", MilestoneMetric.BEST_STREAK, 7, "7 check-ins in a row", "A full week without a gap."),
    STREAK_30("streak30", MilestoneMetric.BEST_STREAK, 30, "30 check-ins in a row", "A month in a row. Impressive."),
    FIRST_MAP("firstMap", MilestoneMetric.MAP_RESULTS, 1, "Burnout map", "You found out where you stand."),
    MAP_DOWN_5("mapDown5", MilestoneMetric.MAP_DROP, 5, "Map score down 5", "Your map score came down 5 points."),
    MAP_DOWN_10("mapDown10", MilestoneMetric.MAP_DROP, 10, "Map score down 10", "Your map score came down 10 points."),
    GOOD_THINGS_10("goodThings10", MilestoneMetric.GOOD_THINGS, 10, "10 good things", "Ten good things noticed."),
    GOOD_THINGS_50("goodThings50", MilestoneMetric.GOOD_THINGS, 50, "50 good things", "Fifty good things. They add up."),
    SESSIONS_10("sessions10", MilestoneMetric.SESSION_DAYS, 10, "10 recovery days", "Ten days with a recovery session."),
    SHIFTS_PLANNED_10("shiftsPlanned10", MilestoneMetric.PLANNED_SHIFTS, 10, "10 shifts planned", "Ten shifts with a sleep plan."),
    HARD_SHIFT_CARE("hardShiftCare", MilestoneMetric.HARD_SHIFTS, 1, "Took a moment", "You looked after yourself after a hard shift.");

    /** Never a "Next" goal, so nobody is nudged towards a hard shift. */
    val isGoal: Boolean get() = this != HARD_SHIFT_CARE

    companion object {
        fun fromId(id: String?): Milestone? = entries.firstOrNull { it.id == id }
    }
}

/** What the milestones are worked out from. */
data class MilestoneStats(
    val checkInDates: List<DayKey> = emptyList(),
    /** Burnout map scores, oldest first. */
    val mapScores: List<Double> = emptyList(),
    /** Good things noted (items, not evenings). */
    val goodThings: Int = 0,
    /** Days in the breathing log. */
    val sessionDays: Int = 0,
    /** Shifts saved in My shifts, past ones included while the store keeps them. */
    val plannedShifts: Int = 0,
    /** Saved "After a hard shift" entries. */
    val hardShifts: Int = 0,
)

data class MilestoneValues(
    val checkIns: Int,
    val bestStreak: Int,
    val mapResults: Int,
    val mapDrop: Int,
    val goodThings: Int,
    val sessionDays: Int,
    val plannedShifts: Int,
    val hardShifts: Int,
) {
    fun of(metric: MilestoneMetric): Int = when (metric) {
        MilestoneMetric.CHECK_INS -> checkIns
        MilestoneMetric.BEST_STREAK -> bestStreak
        MilestoneMetric.MAP_RESULTS -> mapResults
        MilestoneMetric.MAP_DROP -> mapDrop
        MilestoneMetric.GOOD_THINGS -> goodThings
        MilestoneMetric.SESSION_DAYS -> sessionDays
        MilestoneMetric.PLANNED_SHIFTS -> plannedShifts
        MilestoneMetric.HARD_SHIFTS -> hardShifts
    }
}

data class MilestoneResult(
    /** In table order. */
    val reached: List<Milestone>,
    /** The first goal not reached, in table order; null once every goal is reached. */
    val next: Milestone?,
    val values: MilestoneValues,
) {
    /** The value of [milestone]'s measure, for its progress. */
    fun value(milestone: Milestone): Int = values.of(milestone.metric)

    /** 0 to 1, for the thin bar under the "Next" line. */
    fun progress(milestone: Milestone): Float = (value(milestone).toFloat() / milestone.threshold).coerceIn(0f, 1f)
}

object Milestones {
    /** Longest run of consecutive calendar days (duplicates ignored). */
    fun bestStreak(dates: List<DayKey>): Int {
        var best = 0
        var run = 0
        var prev: DayKey? = null
        for (d in dates.toSortedSet()) {
            run = if (prev != null && d.daysSince(prev) == 1) run + 1 else 1
            best = maxOf(best, run)
            prev = d
        }
        return best
    }

    /** First score minus the lowest later one (each rounded half away from zero), never below 0; 0 with fewer than 2 results. */
    fun mapDrop(scores: List<Double>): Int {
        if (scores.size < 2) return 0
        fun whole(x: Double) = roundHalfAwayFromZero(x).toInt()
        return maxOf(0, whole(scores[0]) - scores.drop(1).minOf { whole(it) })
    }

    fun milestones(stats: MilestoneStats): MilestoneResult {
        val values = MilestoneValues(
            checkIns = stats.checkInDates.toSet().size,
            bestStreak = bestStreak(stats.checkInDates),
            mapResults = stats.mapScores.size,
            mapDrop = mapDrop(stats.mapScores),
            goodThings = stats.goodThings,
            sessionDays = stats.sessionDays,
            plannedShifts = stats.plannedShifts,
            hardShifts = stats.hardShifts,
        )
        val reached = Milestone.entries.filter { values.of(it.metric) >= it.threshold }
        val next = Milestone.entries.firstOrNull { it !in reached && it.isGoal }
        return MilestoneResult(reached, next, values)
    }

    // -----------------------------------------------------------------------------------------
    // Wording
    // -----------------------------------------------------------------------------------------

    /** "12 of 30", or "Down 2 of 5 points" for the map score goals. */
    fun progressText(milestone: Milestone, value: Int): String = when (milestone.metric) {
        MilestoneMetric.MAP_DROP -> "Down $value of ${milestone.threshold} points"
        else -> "$value of ${milestone.threshold}"
    }

    /** "Next: 30 check-ins (12 of 30)". */
    fun nextText(result: MilestoneResult): String? =
        result.next?.let { "Next: ${it.badge} (${progressText(it, result.value(it))})" }

    /** "New milestone: {Badge}" on Today. */
    fun newMilestoneText(milestone: Milestone): String = "New milestone: ${milestone.badge}"

    /**
     * The badges, newest first: those reached but not yet in [seen] (the newest), then the
     * seen ones from the last seen to the first. Within one step, the later in the table first.
     */
    fun newestFirst(reached: List<Milestone>, seen: List<String>): List<Milestone> {
        val order = seen.withIndex().associate { (i, id) -> id to i }
        return reached.sortedWith(
            compareByDescending<Milestone> { order[it.id] ?: Int.MAX_VALUE }.thenByDescending { it.ordinal },
        )
    }

    /**
     * [result] with every milestone already [seen] counted as reached, so a badge stays once
     * earned (My shifts drops old shifts when it is saved, so the planned-shifts count can fall
     * back under 10). The "Next" goal is chosen again from what is left; the values are unchanged.
     */
    fun keepingSeen(result: MilestoneResult, seen: Collection<String>): MilestoneResult {
        val reached = Milestone.entries.filter { it in result.reached || it.id in seen }
        val next = Milestone.entries.firstOrNull { it !in reached && it.isGoal }
        return MilestoneResult(reached, next, result.values)
    }

    /** Reached milestones not in [seen], in table order. */
    fun unseen(reached: List<Milestone>, seen: Collection<String>): List<Milestone> = reached.filter { it.id !in seen }

    /** [seen] with [reached] added (each id once, in the order first seen). */
    fun seeing(seen: List<String>, reached: List<Milestone>): List<String> = seen + reached.map { it.id }.filter { it !in seen }

    /** Badges shown on the card before "See all". */
    const val SHOWN_BADGES = 6
}
