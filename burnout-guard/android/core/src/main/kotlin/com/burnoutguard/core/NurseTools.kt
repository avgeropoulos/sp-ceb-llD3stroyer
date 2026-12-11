package com.burnoutguard.core

import java.math.BigDecimal
import java.math.RoundingMode
import java.time.LocalDate
import java.time.format.TextStyle
import java.util.Locale
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/*
 * The nurse tools (docs/NURSE-TOOLS.md), Shiftbloom only: hours and pay, "Should I
 * pick up this shift?" and licence and certification tracking. The reference is
 * tools/nurse_tools_engine.py; NurseTools must match evidence/golden/nurse_tools_cases.json
 * exactly (the iOS app replays the same file): money in integer cents, minutes as integers,
 * and floating sums in the same order as the reference (shift by shift, sorted by date then
 * start). The wording is here too, so it is unit-tested.
 */

/** One shift for pay: it belongs to the [date] it starts. Times are minutes of the day; an end at or before the start is the next day. */
data class PayShift(val date: DayKey, val kind: ShiftSleepKind, val start: Int, val end: Int) {
    companion object {
        fun of(shift: RosterShift): PayShift = PayShift(shift.date, shift.kind, shift.start, shift.end)
    }
}

/**
 * The engine's settings, as the reference takes them: rates per hour in the phone's currency
 * (not cents), [weekStarts] 0 Monday .. 6 Sunday.
 */
data class PayRates(
    val baseRate: Double,
    val eveningDiff: Double = 0.0,
    val nightDiff: Double = 0.0,
    val weekendDiff: Double = 0.0,
    val unpaidBreak: Int = PaySettings.DEFAULT_BREAK,
    val weekStarts: Int = PaySettings.SUNDAY,
    val overtime: Boolean = true,
)

data class PayWeek(val week: Int, val minutes: Int, val overtimeMinutes: Int)

data class PayResult(
    val minutes: Int,
    val regularMinutes: Int,
    val overtimeMinutes: Int,
    val baseCents: Long,
    val overtimeCents: Long,
    val differentialCents: Long,
    val totalCents: Long,
    val weeks: List<PayWeek>,
)

data class ExtraShiftResult(
    val addedMinutes: Int,
    /** Pay with the shift minus pay without it, so overtime counts. */
    val addedCents: Long,
    val weekMinutesBefore: Int,
    val weekMinutesAfter: Int,
    /** Overtime minutes the shift adds to its week (not in the reference's output). */
    val addedOvertimeMinutes: Int,
    val pctBefore: Double?,
    val pctAfter: Double?,
    val hoursPerWeekBefore: Int?,
    val hoursPerWeekAfter: Int?,
)

enum class CredentialState(val id: String) { EXPIRED("expired"), DUE_SOON("dueSoon"), UPCOMING("upcoming"), OK("ok") }

data class CredentialStatus(
    val daysLeft: Int,
    val state: CredentialState,
    /** This credential's CE hours dated inside the current cycle. */
    val ceHours: Double,
    /** Null without a CE requirement. */
    val ceRemaining: Double?,
    /** CE hours a month to finish on time, rounded up to 0.5; null when expired or with no requirement. */
    val hoursPerMonth: Double?,
    /** The reminder dates (90, 30 and 7 days before expiry) that are after today. */
    val reminders: List<DayKey>,
)

object NurseTools {
    /** Minutes a week, US federal rule (FLSA); many employers differ. */
    const val OVERTIME_AFTER = 40 * 60
    const val OVERTIME_RATE = 1.5
    /** The national survey's long-weeks finding: weeks over 48 hours. */
    const val LONG_WEEK = 48 * 60
    val REMIND_DAYS = listOf(90, 30, 7)
    const val DAYS_PER_MONTH = 30.4375
    /** The hours finding the 48-hour line comes from (nurse-findings.json). */
    const val LONG_WEEKS_FINDING = "long-weeks"
    /** The source line of "After a hard shift". */
    const val HARD_SHIFT_EVIDENCE = "the-pause-code-blue"

    /** Rounds half away from zero to the cent, as an integer number of cents. */
    fun cents(x: Double): Long {
        val v = x * 100
        return if (v >= 0) (v + 0.5).toLong() else -((-v + 0.5).toLong())
    }

    fun paidMinutes(start: Int, end: Int, unpaidBreak: Int): Int =
        max(0, ShiftSleepPlanner.shiftLength(start, end) - max(0, unpaidBreak))

    /** 0 Monday .. 6 Sunday. */
    fun weekday(date: DayKey): Int = date.date.dayOfWeek.value - 1

    /** The first day of the pay week holding [date] ([weekStarts] 0 Monday .. 6 Sunday). */
    fun weekStart(date: DayKey, weekStarts: Int): DayKey = date.adding(-Math.floorMod(weekday(date) - weekStarts, 7))

    /** Index of the pay week holding [date], counted from the week containing [anchor]. */
    fun weekIndex(date: DayKey, weekStarts: Int, anchor: DayKey): Int =
        Math.floorDiv(date.daysSince(weekStart(anchor, weekStarts)), 7)

    /**
     * Hours and pay for [shifts]. Overtime: paid minutes over 40 hours in a pay week, at 1.5
     * times the base rate. Differentials are paid per hour on top, not multiplied by overtime.
     * Weekend = the shift starts on Saturday or Sunday. Weeks count from the earliest shift.
     */
    fun pay(shifts: List<PayShift>, rates: PayRates): PayResult {
        if (shifts.isEmpty()) return PayResult(0, 0, 0, 0, 0, 0, 0, emptyList())
        val anchor = shifts.minOf { it.date }
        // sortedWith is stable, like Python's sorted().
        val byWeek = sortedMapOf<Int, MutableList<PayShift>>()
        for (s in shifts.sortedWith(compareBy<PayShift> { it.date }.thenBy { it.start })) {
            byWeek.getOrPut(weekIndex(s.date, rates.weekStarts, anchor)) { mutableListOf() } += s
        }
        var total = 0
        var regular = 0
        var overtime = 0
        var diffMoney = 0.0
        val weeks = mutableListOf<PayWeek>()
        for ((w, list) in byWeek) {
            val mins = list.map { paidMinutes(it.start, it.end, rates.unpaidBreak) }
            val wkTotal = mins.sum()
            val wkOt = if (rates.overtime) max(0, wkTotal - OVERTIME_AFTER) else 0
            total += wkTotal
            overtime += wkOt
            regular += wkTotal - wkOt
            weeks += PayWeek(w, wkTotal, wkOt)
            list.forEachIndexed { i, s ->
                var rate = 0.0
                if (s.kind == ShiftSleepKind.EVENING) {
                    rate += rates.eveningDiff
                } else if (s.kind == ShiftSleepKind.NIGHT) {
                    rate += rates.nightDiff
                }
                if (weekday(s.date) >= 5) rate += rates.weekendDiff
                diffMoney += rate * mins[i] / 60
            }
        }
        val base = rates.baseRate
        val baseC = cents(base * regular / 60)
        val otC = cents(base * OVERTIME_RATE * overtime / 60)
        val diffC = cents(diffMoney)
        return PayResult(total, regular, overtime, baseC, otC, diffC, baseC + otC + diffC, weeks)
    }

    /**
     * "Should I pick up this shift?": [extra] added to its pay week. The percentile uses the map
     * profile's usual hours plus the shift's paid hours (rounded to whole hours, at most 100);
     * the pct fields are null without a [profile].
     */
    fun extraShift(
        profile: NurseProfile?,
        shifts: List<PayShift>,
        extra: PayShift,
        rates: PayRates,
        model: NurseMapModel = NurseMapModel.bundled,
    ): ExtraShiftResult {
        val anchor = (shifts.map { it.date } + extra.date).min()
        val w = weekIndex(extra.date, rates.weekStarts, anchor)
        val sameWeek = shifts.filter { weekIndex(it.date, rates.weekStarts, anchor) == w }
        val before = pay(sameWeek, rates)
        val after = pay(sameWeek + extra, rates)
        val added = paidMinutes(extra.start, extra.end, rates.unpaidBreak)
        var pct0: Double? = null
        var pct1: Double? = null
        var h0: Int? = null
        var h1: Int? = null
        if (profile != null) {
            h0 = profile.hoursPerWeek
            h1 = min(100, profile.hoursPerWeek + (added / 60.0 + 0.5).toInt())
            pct0 = NurseMap.percentile(NurseMap.likelihood(profile, model).likelihood, model.quantiles)
            pct1 = NurseMap.percentile(NurseMap.likelihood(profile.copy(hoursPerWeek = h1), model).likelihood, model.quantiles)
        }
        return ExtraShiftResult(
            addedMinutes = added,
            addedCents = after.totalCents - before.totalCents,
            weekMinutesBefore = before.minutes,
            weekMinutesAfter = after.minutes,
            addedOvertimeMinutes = after.overtimeMinutes - before.overtimeMinutes,
            pctBefore = pct0,
            pctAfter = pct1,
            hoursPerWeekBefore = h0,
            hoursPerWeekAfter = h1,
        )
    }

    /** [date] moved by [years]; 29 February becomes 28 February in a year without one. */
    fun addYears(date: DayKey, years: Int): DayKey {
        val d = date.date
        val year = d.year + years
        return if (d.monthValue == 2 && d.dayOfMonth == 29 && !java.time.Year.isLeap(year.toLong())) {
            DayKey(LocalDate.of(year, 2, 28))
        } else {
            DayKey(d.withYear(year))
        }
    }

    /** Days left, the state, the CE hours in the current cycle, what remains, the pace and the reminder dates. */
    fun credentialStatus(credential: Credential, ceEntries: List<CeEntry>, today: DayKey): CredentialStatus {
        val exp = credential.expires
        val days = exp.daysSince(today)
        val state = when {
            days < 0 -> CredentialState.EXPIRED
            days <= 30 -> CredentialState.DUE_SOON
            days <= 90 -> CredentialState.UPCOMING
            else -> CredentialState.OK
        }
        val start = addYears(exp, -credential.cycleYears)
        var hours = 0.0
        for (e in ceEntries) if (e.credentialId == credential.id && e.date > start && e.date <= exp) hours += e.hours
        val req = credential.ceHoursRequired
        var remaining: Double? = null
        var perMonth: Double? = null
        if (req != null) {
            val r = max(0.0, req - hours)
            remaining = r
            if (days >= 0) {
                val months = max(1.0, days / DAYS_PER_MONTH)
                perMonth = if (r == 0.0) 0.0 else ceil(r / months / 0.5) * 0.5
            }
        }
        val reminders = REMIND_DAYS.map { exp.adding(-it) }.filter { it > today }
        return CredentialStatus(days, state, round4(hours), remaining?.let(::round4), perMonth, reminders)
    }

    /** Python's round(x, 4): the exact value rounded half to even. */
    internal fun round4(x: Double): Double = BigDecimal(x).setScale(4, RoundingMode.HALF_EVEN).toDouble()

    // -----------------------------------------------------------------------------------------
    // Wording (fixed English, like the rest of the nurse tools)
    // -----------------------------------------------------------------------------------------

    /** Paid minutes as hours to one decimal place, without a trailing ".0": "46", "11.5". Rounded half away from zero. */
    fun hoursNumber(minutes: Int): String {
        val tenths = if (minutes >= 0) (minutes * 10L + 30) / 60 else -((-minutes * 10L + 30) / 60)
        val whole = tenths / 10
        val rest = Math.abs(tenths % 10)
        val sign = if (tenths < 0 && whole == 0L) "-" else ""
        return if (rest == 0L) "$sign$whole" else "$sign$whole.$rest"
    }

    /** "46 hours", "11.5 hours", "1 hour". */
    fun hoursText(minutes: Int): String {
        val n = hoursNumber(minutes)
        return if (n == "1") "1 hour" else "$n hours"
    }

    /** Under the big number: "40 regular, 6 overtime", or "34.5 regular" without overtime. */
    fun regularOvertimeLine(result: PayResult): String =
        if (result.overtimeMinutes > 0) {
            "${hoursNumber(result.regularMinutes)} regular, ${hoursNumber(result.overtimeMinutes)} overtime"
        } else {
            "${hoursNumber(result.regularMinutes)} regular"
        }

    /** "About $2,301.00 before tax". */
    fun aboutBeforeTax(money: String): String = "About $money before tax"

    const val ESTIMATE_LINE = "An estimate from your shifts and pay settings, not a payslip."
    const val ADD_RATE_LINE = "Add your pay rate to see an estimate."
    const val OVERTIME_RULES_LINE = "Many employers have their own overtime rules. Check yours."
    const val LONG_WEEK_LINE = "Weeks over 48 hours go with more burnout in the national survey. Protect your days off after this one."
    const val PICK_UP_FOOTER = "Your call. Extra money can matter a lot; so can rest."

    /** "Week of Dec 6: 46 hours (6 overtime)", the overtime part only when there is some. [weekOf] is "Dec 6". */
    fun weekRow(weekOf: String, week: PayWeek): String {
        val ot = if (week.overtimeMinutes > 0) " (${hoursNumber(week.overtimeMinutes)} overtime)" else ""
        return "Week of $weekOf: ${hoursText(week.minutes)}$ot"
    }

    /** True when a week in the period passes 48 hours. */
    fun hasLongWeek(result: PayResult): Boolean = result.weeks.any { it.minutes > LONG_WEEK }

    /** "+11.5 hours, about +$670.87 before tax", or "+11.5 hours" without a pay rate ([money] null). */
    fun extraHoursLine(result: ExtraShiftResult, money: String?): String {
        val hours = "+${hoursText(result.addedMinutes)}"
        return if (money == null) hours else "$hours, about +$money before tax"
    }

    /** "6 of those hours are overtime.", or null when the shift adds no overtime. */
    fun extraOvertimeLine(result: ExtraShiftResult): String? {
        if (result.addedOvertimeMinutes <= 0) return null
        val n = hoursNumber(result.addedOvertimeMinutes)
        return if (n == "1") "1 of those hours is overtime." else "$n of those hours are overtime."
    }

    /** "That week: 34.5 hours, then 46." */
    fun extraWeekLine(result: ExtraShiftResult): String =
        "That week: ${hoursText(result.weekMinutesBefore)}, then ${hoursNumber(result.weekMinutesAfter)}."

    /** The map line, or null without a burnout map profile. Both numbers rounded. */
    fun extraMapLine(result: ExtraShiftResult): String? {
        val before = result.pctBefore ?: return null
        val after = result.pctAfter ?: return null
        return "If extra shifts like this became a weekly habit: your work load would go from heavier than " +
            "${NurseMap.rounded(before)} to heavier than ${NurseMap.rounded(after)} of 100 US nurses."
    }

    /** The status chip: "Expired", "{d} days left" (90 days or less) or "{m} months left". */
    fun chipText(status: CredentialStatus): String = when {
        status.state == CredentialState.EXPIRED -> "Expired"
        status.daysLeft <= 90 -> if (status.daysLeft == 1) "1 day left" else "${status.daysLeft} days left"
        else -> {
            val months = (status.daysLeft / DAYS_PER_MONTH).toInt()
            if (months == 1) "1 month left" else "$months months left"
        }
    }

    /** CE hours as entered: "7.5", "16", "2.25". */
    fun ceNumber(hours: Double): String {
        val r = round4(hours)
        return if (r == Math.floor(r)) r.toLong().toString() else BigDecimal(r.toString()).stripTrailingZeros().toPlainString()
    }

    /** "17.5 of 30 CE hours". */
    fun ceProgress(status: CredentialStatus, required: Double): String = "${ceNumber(status.ceHours)} of ${ceNumber(required)} CE hours"

    /** "2 hours a month to finish on time", or null when there is no pace to show. */
    fun paceLine(status: CredentialStatus): String? {
        val pace = status.hoursPerMonth ?: return null
        if (pace <= 0.0) return null
        val n = ceNumber(pace)
        return if (n == "1") "1 hour a month to finish on time" else "$n hours a month to finish on time"
    }

    /** "RN licence expires in 30 days". */
    fun reminderTitle(name: String, days: Int): String = if (days == 1) "$name expires in 1 day" else "$name expires in $days days"

    /** With CE hours remaining: "12.5 CE hours still to go. Open the app to plan them." */
    fun reminderBody(status: CredentialStatus): String {
        val remaining = status.ceRemaining
        return if (remaining != null && remaining > 0) {
            val n = ceNumber(remaining)
            if (n == "1") "1 CE hour still to go. Open the app to plan them." else "$n CE hours still to go. Open the app to plan them."
        } else {
            "Renewal coming up. Open the app to see what's left."
        }
    }

    /** "Dec 6". Fixed English, like the rest of the wording. */
    fun shortDate(date: DayKey): String = "${date.date.month.getDisplayName(TextStyle.SHORT, Locale.US)} ${date.day}"
}

// ---------------------------------------------------------------------------------------------
// What is saved: pay settings, credentials, CE entries and hard-shift entries
// ---------------------------------------------------------------------------------------------

/**
 * "Pay settings". Money is kept in integer cents of the phone's currency. [weekStarts] is
 * 0 Monday .. 6 Sunday, as the engine takes it. [periodStart] is the first day of any
 * current pay period, or null to start on this week's first day.
 */
data class PaySettings(
    val baseRateCents: Long? = null,
    val eveningDiffCents: Long = 0,
    val nightDiffCents: Long = 0,
    val weekendDiffCents: Long = 0,
    val unpaidBreak: Int = DEFAULT_BREAK,
    val weekStarts: Int = SUNDAY,
    val overtime: Boolean = true,
    /** 1 (weekly) or 2 (every 2 weeks). */
    val periodWeeks: Int = 2,
    val periodStart: DayKey? = null,
) {
    val hasRate: Boolean get() = baseRateCents != null

    val rates: PayRates
        get() = PayRates(
            baseRate = (baseRateCents ?: 0) / 100.0,
            eveningDiff = eveningDiffCents / 100.0,
            nightDiff = nightDiffCents / 100.0,
            weekendDiff = weekendDiffCents / 100.0,
            unpaidBreak = unpaidBreak,
            weekStarts = weekStarts,
            overtime = overtime,
        )

    private val periodDays: Int get() = 7 * periodWeeks.coerceIn(1, 2)

    /** The first day of the pay period holding [today]. */
    fun currentPeriodStart(today: DayKey): DayKey {
        val anchor = periodStart ?: NurseTools.weekStart(today, weekStarts)
        return anchor.adding(Math.floorDiv(today.daysSince(anchor), periodDays) * periodDays)
    }

    /** The current period, first and last day. */
    fun currentPeriod(today: DayKey): Pair<DayKey, DayKey> {
        val start = currentPeriodStart(today)
        return start to start.adding(periodDays - 1)
    }

    /** The first day of the previous pay period: the roster keeps shifts from here on. */
    fun previousPeriodStart(today: DayKey): DayKey = currentPeriodStart(today).adding(-periodDays)

    /** Hours and pay for the current period, from the roster's shifts in it. */
    fun periodPay(roster: ShiftRoster, today: DayKey): PayResult {
        val (start, end) = currentPeriod(today)
        return NurseTools.pay(roster.shifts.filter { it.date in start..end }.map(PayShift::of), rates)
    }

    /** The first day of a result's week [week] (weeks count from the earliest shift of [shifts]). */
    fun weekOf(shifts: List<PayShift>, week: Int): DayKey? {
        val anchor = shifts.minOfOrNull { it.date } ?: return null
        return NurseTools.weekStart(anchor, weekStarts).adding(7 * week)
    }

    fun toValue(): Map<String, Any> = buildMap {
        baseRateCents?.let { put("baseRateCents", it) }
        put("eveningDiffCents", eveningDiffCents)
        put("nightDiffCents", nightDiffCents)
        put("weekendDiffCents", weekendDiffCents)
        put("unpaidBreak", unpaidBreak)
        put("weekStarts", weekStarts)
        put("overtime", overtime)
        put("periodWeeks", periodWeeks)
        periodStart?.let { put("periodStart", it.toString()) }
    }

    companion object {
        const val DEFAULT_BREAK = 30
        /** 0 Monday .. 6 Sunday. */
        const val SUNDAY = 6
        const val MAX_BREAK = 120

        /** The weekdays in the order "Week starts on" lists them: Sunday to Saturday. */
        val WEEK_START_CHOICES = listOf(6, 0, 1, 2, 3, 4, 5)

        @Suppress("UNCHECKED_CAST")
        internal fun fromValue(v: Map<String, Any?>): PaySettings = PaySettings(
            baseRateCents = (v["baseRateCents"] as? Double)?.toLong()?.coerceAtLeast(0),
            eveningDiffCents = ((v["eveningDiffCents"] as? Double)?.toLong() ?: 0).coerceAtLeast(0),
            nightDiffCents = ((v["nightDiffCents"] as? Double)?.toLong() ?: 0).coerceAtLeast(0),
            weekendDiffCents = ((v["weekendDiffCents"] as? Double)?.toLong() ?: 0).coerceAtLeast(0),
            unpaidBreak = ((v["unpaidBreak"] as? Double)?.toInt() ?: DEFAULT_BREAK).coerceIn(0, MAX_BREAK),
            weekStarts = ((v["weekStarts"] as? Double)?.toInt() ?: SUNDAY).coerceIn(0, 6),
            overtime = v["overtime"] as? Boolean ?: true,
            periodWeeks = ((v["periodWeeks"] as? Double)?.toInt() ?: 2).coerceIn(1, 2),
            periodStart = (v["periodStart"] as? String)?.let(DayKey::parse),
        )
    }
}

/** A licence or certification. [ceHoursRequired] null means no continuing education is tracked. */
data class Credential(
    val id: String,
    val name: String,
    val expires: DayKey,
    val ceHoursRequired: Double? = null,
    val cycleYears: Int = DEFAULT_CYCLE,
    /** Reminders 90, 30 and 7 days before expiry; on by default. */
    val reminders: Boolean = true,
) {
    fun toValue(): Map<String, Any> = buildMap {
        put("id", id)
        put("name", name)
        put("expires", expires.toString())
        ceHoursRequired?.let { put("ceHoursRequired", it) }
        put("cycleYears", cycleYears)
        put("reminders", reminders)
    }

    companion object {
        const val DEFAULT_CYCLE = 2
        const val MAX_NAME = 60

        /** The quick picks; any other name is allowed too. */
        val QUICK_PICKS = listOf("RN license", "LPN/LVN license", "BLS", "ACLS", "PALS", "NRP", "TNCC", "Specialty certification")

        internal fun fromValue(v: Map<String, Any?>): Credential? {
            val id = v["id"] as? String ?: return null
            val name = (v["name"] as? String)?.trim()?.take(MAX_NAME)?.takeIf { it.isNotEmpty() } ?: return null
            val expires = (v["expires"] as? String)?.let(DayKey::parse) ?: return null
            return Credential(
                id, name, expires,
                ceHoursRequired = (v["ceHoursRequired"] as? Double)?.takeIf { it > 0 },
                cycleYears = ((v["cycleYears"] as? Double)?.toInt() ?: DEFAULT_CYCLE).coerceIn(1, 10),
                reminders = v["reminders"] as? Boolean ?: true,
            )
        }
    }
}

/** Continuing education hours for one credential. Hours are in quarter hours. */
data class CeEntry(
    val id: String,
    val credentialId: String,
    val date: DayKey,
    val title: String,
    val provider: String,
    val hours: Double,
) {
    fun toValue(): Map<String, Any> = mapOf(
        "id" to id, "credentialId" to credentialId, "date" to date.toString(),
        "title" to title, "provider" to provider, "hours" to hours,
    )

    companion object {
        const val MAX_TEXT = 120

        /** Hours to the quarter hour, at least a quarter. */
        fun quarterHours(hours: Double): Double = max(0.25, Math.round(hours * 4) / 4.0)

        internal fun fromValue(v: Map<String, Any?>): CeEntry? {
            val hours = (v["hours"] as? Double)?.takeIf { it > 0 } ?: return null
            return CeEntry(
                id = v["id"] as? String ?: return null,
                credentialId = v["credentialId"] as? String ?: return null,
                date = (v["date"] as? String)?.let(DayKey::parse) ?: return null,
                title = (v["title"] as? String).orEmpty().take(MAX_TEXT),
                provider = (v["provider"] as? String).orEmpty().take(MAX_TEXT),
                hours = hours,
            )
        }
    }
}

/** A saved "After a hard shift": private. [feelings] are the chips' ids. */
data class HardShiftEntry(val date: DayKey, val feelings: List<String>, val note: String) {
    fun toValue(): Map<String, Any> = mapOf("date" to date.toString(), "feelings" to feelings, "note" to note)

    companion object {
        const val MAX_NOTE = 500

        internal fun fromValue(v: Map<String, Any?>): HardShiftEntry? {
            val date = (v["date"] as? String)?.let(DayKey::parse) ?: return null
            return HardShiftEntry(
                date = date,
                feelings = (v["feelings"] as? List<*>).orEmpty().filterIsInstance<String>(),
                note = (v["note"] as? String).orEmpty().take(MAX_NOTE),
            )
        }
    }
}

/** The feelings chips on step 2 of "After a hard shift", in order. */
enum class HardShiftFeeling(val id: String, val label: String) {
    SAD("sad", "Sad"),
    SHAKEN("shaken", "Shaken"),
    NUMB("numb", "Numb"),
    ANGRY("angry", "Angry"),
    GUILTY("guilty", "Guilty"),
    EXHAUSTED("exhausted", "Exhausted"),
    OK("ok", "OK, actually");

    companion object {
        fun fromId(id: String): HardShiftFeeling? = entries.firstOrNull { it.id == id }
    }
}

/**
 * Everything the nurse tools keep on the phone: pay settings (null until saved), credentials,
 * CE entries, hard-shift entries, and the day the next-day card was dismissed. Written into
 * the export (not the dismissal) and removed by Delete.
 */
data class NurseToolsRecord(
    val paySettings: PaySettings? = null,
    val credentials: List<Credential> = emptyList(),
    val ceEntries: List<CeEntry> = emptyList(),
    val hardShifts: List<HardShiftEntry> = emptyList(),
    /** The day "I'm OK" was tapped on the next-day card. */
    val hardShiftCardDismissed: DayKey? = null,
) {
    val pay: PaySettings get() = paySettings ?: PaySettings()

    /** Sorted by expiry, then name. */
    val sortedCredentials: List<Credential> get() = credentials.sortedWith(compareBy<Credential> { it.expires }.thenBy { it.name })

    fun credential(id: String): Credential? = credentials.firstOrNull { it.id == id }

    fun entries(credentialId: String): List<CeEntry> = ceEntries.filter { it.credentialId == credentialId }

    /** Adds or replaces [credential] (by id). */
    fun saving(credential: Credential): NurseToolsRecord =
        copy(credentials = credentials.filter { it.id != credential.id } + credential)

    /** Removes a credential and its CE entries. */
    fun deleting(credentialId: String): NurseToolsRecord =
        copy(credentials = credentials.filter { it.id != credentialId }, ceEntries = ceEntries.filter { it.credentialId != credentialId })

    fun adding(entry: CeEntry): NurseToolsRecord = copy(ceEntries = (ceEntries.filter { it.id != entry.id } + entry).sortedBy { it.date })

    /** "Renewed": a new expiry date; the old CE entries are kept. */
    fun renewing(credentialId: String, expires: DayKey): NurseToolsRecord =
        copy(credentials = credentials.map { if (it.id == credentialId) it.copy(expires = expires) else it })

    /** The CE entries in the credential's current cycle, newest first. */
    fun cycleEntries(credential: Credential): List<CeEntry> {
        val start = NurseTools.addYears(credential.expires, -credential.cycleYears)
        return entries(credential.id).filter { it.date > start && it.date <= credential.expires }.sortedByDescending { it.date }
    }

    fun status(credential: Credential, today: DayKey): CredentialStatus = NurseTools.credentialStatus(credential, ceEntries, today)

    /**
     * Saves a hard-shift entry for its date (one per date). Saving again that day replaces only
     * what was given: empty feelings or a blank note keep the earlier ones, so a second pass
     * through the screen never wipes what was written the first time.
     */
    fun savingHardShift(entry: HardShiftEntry): NurseToolsRecord {
        val earlier = hardShifts.firstOrNull { it.date == entry.date }
        val merged = if (earlier == null) {
            entry
        } else {
            entry.copy(
                feelings = entry.feelings.ifEmpty { earlier.feelings },
                note = entry.note.ifBlank { earlier.note },
            )
        }
        return copy(hardShifts = (hardShifts.filter { it.date != entry.date } + merged).sortedBy { it.date })
    }

    /** Today's quiet card: shown the day after a saved entry, until "I'm OK". */
    fun showsHardShiftCard(today: DayKey): Boolean =
        hardShifts.any { it.date == today.adding(-1) } && hardShiftCardDismissed != today

    /** Hard-shift entries' dates, for Your month. */
    val hardShiftDays: List<DayKey> get() = hardShifts.map { it.date }

    val isEmpty: Boolean get() = paySettings == null && credentials.isEmpty() && ceEntries.isEmpty() && hardShifts.isEmpty()

    fun toValue(): Map<String, Any> = buildMap {
        paySettings?.let { put("paySettings", it.toValue()) }
        put("credentials", credentials.map { it.toValue() })
        put("ceEntries", ceEntries.map { it.toValue() })
        put("hardShifts", hardShifts.map { it.toValue() })
        hardShiftCardDismissed?.let { put("hardShiftCardDismissed", it.toString()) }
    }

    fun encode(): String = Json.pretty(toValue())

    companion object {
        /** Reads what [encode] wrote. Unreadable parts are skipped; unreadable text gives an empty record. */
        @Suppress("UNCHECKED_CAST")
        fun decode(text: String?): NurseToolsRecord {
            if (text.isNullOrBlank()) return NurseToolsRecord()
            return try {
                val v = JsonReader.parse(text) as Map<String, Any?>
                fun list(key: String) = (v[key] as? List<Any?>).orEmpty().mapNotNull { it as? Map<String, Any?> }
                NurseToolsRecord(
                    paySettings = (v["paySettings"] as? Map<String, Any?>)?.let(PaySettings::fromValue),
                    credentials = list("credentials").mapNotNull(Credential::fromValue).distinctBy { it.id },
                    ceEntries = list("ceEntries").mapNotNull(CeEntry::fromValue).distinctBy { it.id },
                    hardShifts = list("hardShifts").mapNotNull(HardShiftEntry::fromValue).associateBy { it.date }.values.sortedBy { it.date },
                    hardShiftCardDismissed = (v["hardShiftCardDismissed"] as? String)?.let(DayKey::parse),
                )
            } catch (_: Exception) {
                NurseToolsRecord()
            }
        }
    }
}
