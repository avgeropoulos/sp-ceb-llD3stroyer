package com.burnoutguard.core

import java.io.File
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/**
 * Replays evidence/golden/nurse_tools_cases.json, written by the Python reference
 * (tools/nurse_tools_engine.py --write-golden): money to the cent and minutes exactly. The iOS
 * tests replay the same file.
 */
class NurseToolsGoldenTest {
    private val golden = JSONObject(File(System.getProperty("nurseToolsGolden")).readText())

    private fun day(s: String) = DayKey.parse(s)!!

    private fun shift(o: JSONObject) = PayShift(day(o.getString("date")), ShiftSleepKind.fromId(o.getString("kind"))!!, o.getInt("start"), o.getInt("end"))

    private fun shifts(a: JSONArray) = (0 until a.length()).map { shift(a.getJSONObject(it)) }

    private fun rates(o: JSONObject) = PayRates(
        baseRate = o.getDouble("baseRate"),
        eveningDiff = o.getDouble("eveningDiff"),
        nightDiff = o.getDouble("nightDiff"),
        weekendDiff = o.getDouble("weekendDiff"),
        unpaidBreak = o.getInt("unpaidBreak"),
        weekStarts = o.getInt("weekStarts"),
        overtime = o.getBoolean("overtime"),
    )

    private fun profile(o: JSONObject) = NurseProfile(
        sex = NurseSex.fromRawValue(o.getString("sex"))!!,
        age = o.getInt("age"),
        yearsInNursing = o.getInt("yearsInNursing"),
        hoursPerWeek = o.getInt("hoursPerWeek"),
        setting = CareSetting.fromRawValue(o.getString("setting"))!!,
        directCare = o.getBoolean("directCare"),
        shiftLength = ShiftLength.fromRawValue(o.getString("shiftLength")),
        breaks = BreakAccess.fromRawValue(o.getString("breaks")),
        patientsPerNurse = if (o.isNull("patientsPerNurse")) null else o.getInt("patientsPerNurse"),
    )

    private fun nullableDouble(o: JSONObject, key: String): Double? = if (o.isNull(key)) null else o.getDouble(key)

    @Test
    fun payMatchesTheReference() {
        val cases = golden.getJSONArray("payCases")
        assertEquals(8, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val e = c.getJSONObject("expected")
            val got = NurseTools.pay(shifts(c.getJSONArray("shifts")), rates(c.getJSONObject("settings")))
            assertEquals("$name minutes", e.getInt("minutes"), got.minutes)
            assertEquals("$name regular", e.getInt("regularMinutes"), got.regularMinutes)
            assertEquals("$name overtime", e.getInt("overtimeMinutes"), got.overtimeMinutes)
            assertEquals("$name base", e.getLong("baseCents"), got.baseCents)
            assertEquals("$name overtime cents", e.getLong("overtimeCents"), got.overtimeCents)
            assertEquals("$name differential", e.getLong("differentialCents"), got.differentialCents)
            assertEquals("$name total", e.getLong("totalCents"), got.totalCents)
            val weeks = e.getJSONArray("weeks")
            assertEquals("$name weeks", weeks.length(), got.weeks.size)
            for (w in 0 until weeks.length()) {
                val ew = weeks.getJSONObject(w)
                assertEquals("$name week $w", PayWeek(ew.getInt("week"), ew.getInt("minutes"), ew.getInt("overtimeMinutes")), got.weeks[w])
            }
        }
    }

    @Test
    fun extraShiftsMatchTheReference() {
        val cases = golden.getJSONArray("extraShiftCases")
        assertEquals(5, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val e = c.getJSONObject("expected")
            val profile = if (c.isNull("profile")) null else profile(c.getJSONObject("profile"))
            val got = NurseTools.extraShift(profile, shifts(c.getJSONArray("shifts")), shift(c.getJSONObject("extra")), rates(c.getJSONObject("settings")))
            assertEquals("$name added", e.getInt("addedMinutes"), got.addedMinutes)
            assertEquals("$name cents", e.getLong("addedCents"), got.addedCents)
            assertEquals("$name before", e.getInt("weekMinutesBefore"), got.weekMinutesBefore)
            assertEquals("$name after", e.getInt("weekMinutesAfter"), got.weekMinutesAfter)
            assertEquals("$name pct before", nullableDouble(e, "pctBefore"), got.pctBefore)
            assertEquals("$name pct after", nullableDouble(e, "pctAfter"), got.pctAfter)
            assertEquals("$name hours before", if (e.isNull("hoursPerWeekBefore")) null else e.getInt("hoursPerWeekBefore"), got.hoursPerWeekBefore)
            assertEquals("$name hours after", if (e.isNull("hoursPerWeekAfter")) null else e.getInt("hoursPerWeekAfter"), got.hoursPerWeekAfter)
        }
    }

    @Test
    fun credentialsMatchTheReference() {
        val cases = golden.getJSONArray("credentialCases")
        assertEquals(6, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val e = c.getJSONObject("expected")
            val cred = c.getJSONObject("credential")
            val credential = Credential(
                id = cred.getString("id"),
                name = cred.getString("name"),
                expires = day(cred.getString("expires")),
                ceHoursRequired = nullableDouble(cred, "ceHoursRequired"),
                cycleYears = cred.optInt("cycleYears", Credential.DEFAULT_CYCLE),
            )
            val ce = c.getJSONArray("ceEntries")
            val entries = (0 until ce.length()).map {
                val o = ce.getJSONObject(it)
                CeEntry("e$it", o.getString("credentialId"), day(o.getString("date")), "", "", o.getDouble("hours"))
            }
            val got = NurseTools.credentialStatus(credential, entries, day(c.getString("today")))
            assertEquals("$name days", e.getInt("daysLeft"), got.daysLeft)
            assertEquals("$name state", e.getString("state"), got.state.id)
            assertEquals("$name ce", e.getDouble("ceHours"), got.ceHours, 0.0)
            assertEquals("$name remaining", nullableDouble(e, "ceRemaining"), got.ceRemaining)
            assertEquals("$name per month", nullableDouble(e, "hoursPerMonth"), got.hoursPerMonth)
            val reminders = e.getJSONArray("reminders")
            assertEquals("$name reminders", (0 until reminders.length()).map { day(reminders.getString(it)) }, got.reminders)
        }
    }
}

class NurseToolsTest {
    private val today = DayKey(2026, 12, 6)
    private fun night(d: DayKey) = PayShift(d, ShiftSleepKind.NIGHT, 19 * 60, 7 * 60)
    private val rates = PayRates(42.5, 2.0, 4.75, 3.0)

    @Test
    fun centsRoundHalfAwayFromZero() {
        assertEquals(1L, NurseTools.cents(0.005))
        assertEquals(-1L, NurseTools.cents(-0.005))
        assertEquals(0L, NurseTools.cents(0.0049))
        assertEquals(146625L, NurseTools.cents(1466.25))
    }

    @Test
    fun weeksAreAnchoredToTheEarliestDate() {
        // Sunday Dec 6 2026; weeks start on Sunday (6).
        assertEquals(DayKey(2026, 12, 6), NurseTools.weekStart(DayKey(2026, 12, 12), 6))
        assertEquals(0, NurseTools.weekIndex(DayKey(2026, 12, 12), 6, DayKey(2026, 12, 7)))
        assertEquals(1, NurseTools.weekIndex(DayKey(2026, 12, 13), 6, DayKey(2026, 12, 7)))
        assertEquals(-1, NurseTools.weekIndex(DayKey(2026, 12, 5), 6, DayKey(2026, 12, 7)))
        // Monday start.
        assertEquals(DayKey(2026, 12, 7), NurseTools.weekStart(DayKey(2026, 12, 13), 0))
    }

    @Test
    fun leapDayGoesBackToTheTwentyEighth() {
        assertEquals(DayKey(2025, 2, 28), NurseTools.addYears(DayKey(2028, 2, 29), -3))
        assertEquals(DayKey(2024, 2, 29), NurseTools.addYears(DayKey(2028, 2, 29), -4))
        assertEquals(DayKey(2025, 6, 30), NurseTools.addYears(DayKey(2027, 6, 30), -2))
    }

    @Test
    fun hoursWording() {
        assertEquals("46", NurseTools.hoursNumber(46 * 60))
        assertEquals("11.5", NurseTools.hoursNumber(690))
        assertEquals("0.4", NurseTools.hoursNumber(25))
        assertEquals("46 hours", NurseTools.hoursText(2760))
        assertEquals("1 hour", NurseTools.hoursText(60))
        assertEquals("0 hours", NurseTools.hoursText(0))
        val four = NurseTools.pay((7..10).map { night(DayKey(2026, 12, it)) }, rates)
        assertEquals("40 regular, 6 overtime", NurseTools.regularOvertimeLine(four))
        val three = NurseTools.pay((7..9).map { night(DayKey(2026, 12, it)) }, rates)
        assertEquals("34.5 regular", NurseTools.regularOvertimeLine(three))
        assertEquals("About \$2,301.00 before tax", NurseTools.aboutBeforeTax("\$2,301.00"))
        assertEquals("Week of Dec 6: 46 hours (6 overtime)", NurseTools.weekRow("Dec 6", four.weeks.single()))
        assertEquals("Week of Dec 6: 34.5 hours", NurseTools.weekRow("Dec 6", three.weeks.single()))
        assertEquals("Dec 6", NurseTools.shortDate(today))
    }

    @Test
    fun theLongWeekLineShowsOver48Hours() {
        assertEquals(
            "Weeks over 48 hours go with more burnout in the national survey. Protect your days off after this one.",
            NurseTools.LONG_WEEK_LINE,
        )
        // Four nights: 46 hours, not over 48.
        assertFalse(NurseTools.hasLongWeek(NurseTools.pay((7..10).map { night(DayKey(2026, 12, it)) }, rates)))
        // Five nights: 57.5 hours.
        assertTrue(NurseTools.hasLongWeek(NurseTools.pay((7..11).map { night(DayKey(2026, 12, it)) }, rates)))
        // Exactly 48 hours is not over.
        val exactly = PayRates(40.0, unpaidBreak = 0)
        assertFalse(NurseTools.hasLongWeek(NurseTools.pay((7..10).map { night(DayKey(2026, 12, it)) }, exactly)))
    }

    @Test
    fun extraShiftWording() {
        val three = (7..9).map { night(DayKey(2026, 12, it)) }
        val profile = NurseProfile(NurseSex.FEMALE, 31, 6, 36, CareSetting.HOSPITAL, true, ShiftLength.TWELVE_PLUS, BreakAccess.SOMETIMES, 5)
        val r = NurseTools.extraShift(profile, three, night(DayKey(2026, 12, 11)), rates)
        assertEquals(360, r.addedOvertimeMinutes)
        assertEquals("+11.5 hours, about +\$670.87 before tax", NurseTools.extraHoursLine(r, "\$670.87"))
        assertEquals("+11.5 hours", NurseTools.extraHoursLine(r, null))
        assertEquals("6 of those hours are overtime.", NurseTools.extraOvertimeLine(r))
        assertEquals("That week: 34.5 hours, then 46.", NurseTools.extraWeekLine(r))
        assertEquals(
            "If extra shifts like this became a weekly habit: your work load would go from heavier than 69 to heavier than 93 of 100 US nurses.",
            NurseTools.extraMapLine(r),
        )
        val quiet = NurseTools.extraShift(null, listOf(night(DayKey(2026, 12, 7))), night(DayKey(2026, 12, 9)), rates)
        assertNull(NurseTools.extraOvertimeLine(quiet))
        assertNull(NurseTools.extraMapLine(quiet))
        assertEquals("1 of those hours is overtime.", NurseTools.extraOvertimeLine(quiet.copy(addedOvertimeMinutes = 60)))
        assertEquals("Your call. Extra money can matter a lot; so can rest.", NurseTools.PICK_UP_FOOTER)
    }

    @Test
    fun credentialWording() {
        val rn = Credential("rn", "RN licence", DayKey(2027, 6, 30), 30.0)
        val entries = listOf(CeEntry("a", "rn", DayKey(2025, 8, 1), "Sepsis update", "ANCC", 10.0), CeEntry("b", "rn", DayKey(2026, 3, 15), "Pain", "", 7.5))
        val ok = NurseTools.credentialStatus(rn, entries, today)
        assertEquals("6 months left", NurseTools.chipText(ok))
        assertEquals("17.5 of 30 CE hours", NurseTools.ceProgress(ok, 30.0))
        assertEquals("2 hours a month to finish on time", NurseTools.paceLine(ok))
        assertEquals("12.5 CE hours still to go. Open the app to plan them.", NurseTools.reminderBody(ok))
        val soon = NurseTools.credentialStatus(rn.copy(expires = DayKey(2026, 12, 31)), entries, today)
        assertEquals("25 days left", NurseTools.chipText(soon))
        assertEquals("1 day left", NurseTools.chipText(NurseTools.credentialStatus(rn.copy(expires = today.adding(1)), entries, today)))
        assertEquals("Expired", NurseTools.chipText(NurseTools.credentialStatus(rn.copy(expires = today.adding(-1)), entries, today)))
        val bls = NurseTools.credentialStatus(Credential("bls", "BLS", DayKey(2027, 2, 1)), emptyList(), today)
        assertEquals("57 days left", NurseTools.chipText(bls))
        assertNull(NurseTools.paceLine(bls))
        assertEquals("Renewal coming up. Open the app to see what's left.", NurseTools.reminderBody(bls))
        assertEquals("BLS expires in 30 days", NurseTools.reminderTitle("BLS", 30))
        assertEquals("BLS expires in 1 day", NurseTools.reminderTitle("BLS", 1))
        assertEquals("2.25", NurseTools.ceNumber(2.25))
        assertEquals(2.25, CeEntry.quarterHours(2.3), 0.0)
        assertEquals(0.25, CeEntry.quarterHours(0.0), 0.0)
    }

    @Test
    fun payPeriodsAndTheRosterKeepsTheirShifts() {
        // Default: every 2 weeks, from this week's Sunday.
        val settings = PaySettings(baseRateCents = 4250)
        assertEquals(DayKey(2026, 12, 6) to DayKey(2026, 12, 19), settings.currentPeriod(today))
        assertEquals(DayKey(2026, 11, 22), settings.previousPeriodStart(today))
        // A set start rolls forward in whole periods.
        val set = settings.copy(periodStart = DayKey(2026, 11, 1))
        assertEquals(DayKey(2026, 11, 29), set.currentPeriodStart(today))
        assertEquals(DayKey(2026, 12, 6), set.copy(periodWeeks = 1).currentPeriodStart(today))
        assertEquals(42.5, settings.rates.baseRate, 0.0)
        // The roster keeps the previous period too (and still yesterday at least).
        val roster = listOf(-20, -14, -2, 3).fold(ShiftRoster()) { r, d -> r.setting(today.adding(d), RosterShift.defaults(today.adding(d), ShiftSleepKind.DAY)) }
        assertEquals(listOf(-14, -2, 3).map { today.adding(it) }, roster.loaded(today, settings.previousPeriodStart(today)).shifts.map { it.date })
        assertEquals(listOf(3).map { today.adding(it) }, roster.loaded(today).shifts.map { it.date })
        // Period pay counts the period's shifts, past and planned.
        val pay = settings.periodPay(roster, today)
        assertEquals(690, pay.minutes)
        assertEquals(DayKey(2026, 12, 6), settings.weekOf(listOf(PayShift.of(roster.on(today.adding(3))!!)), 0))
    }

    @Test
    fun theRecordRoundTripsAndIsExportedOnlyWhenUsed() {
        val record = NurseToolsRecord(
            paySettings = PaySettings(baseRateCents = 4250, nightDiffCents = 475, weekStarts = 0, periodStart = today),
            credentials = listOf(Credential("rn", "RN licence", DayKey(2027, 6, 30), 30.0), Credential("bls", "BLS", DayKey(2027, 2, 1), reminders = false)),
            ceEntries = listOf(CeEntry("a", "rn", DayKey(2026, 3, 15), "Pain", "ANCC", 7.5)),
            hardShifts = listOf(HardShiftEntry(today, listOf("sad", "numb"), "A long night")),
            hardShiftCardDismissed = today,
        )
        assertEquals(record, NurseToolsRecord.decode(record.encode()))
        assertEquals(NurseToolsRecord(), NurseToolsRecord.decode("{"))
        val json = JSONObject(DataExport.toJson(StoredData(nurseTools = record)))
        assertEquals(4250, json.getJSONObject("paySettings").getInt("baseRateCents"))
        // Sorted by expiry.
        assertEquals("bls", json.getJSONArray("credentials").getJSONObject(0).getString("id"))
        assertEquals(7.5, json.getJSONArray("ceEntries").getJSONObject(0).getDouble("hours"), 0.0)
        assertEquals("numb", json.getJSONArray("hardShifts").getJSONObject(0).getJSONArray("feelings").getString(1))
        assertFalse(json.has("hardShiftCardDismissed"))
        val empty = DataExport.toJson(StoredData())
        for (key in listOf("paySettings", "credentials", "ceEntries", "hardShifts")) assertFalse(key, empty.contains("\"$key\""))
        // Only what is used.
        val onlyHard = JSONObject(DataExport.toJson(StoredData(nurseTools = NurseToolsRecord(hardShifts = record.hardShifts))))
        assertTrue(onlyHard.has("hardShifts"))
        assertFalse(onlyHard.has("credentials") || onlyHard.has("paySettings") || onlyHard.has("ceEntries"))
    }

    @Test
    fun credentialsRenewDeleteAndTheCycle() {
        var record = NurseToolsRecord()
            .saving(Credential("rn", "RN licence", DayKey(2027, 6, 30), 30.0))
            .saving(Credential("bls", "BLS", DayKey(2027, 2, 1)))
            .adding(CeEntry("old", "rn", DayKey(2025, 6, 30), "Old", "", 20.0))
            .adding(CeEntry("a", "rn", DayKey(2026, 3, 15), "Pain", "", 7.5))
        assertEquals(listOf("bls", "rn"), record.sortedCredentials.map { it.id })
        // The cycle runs after Jun 30 2025, so the entry on that day is outside it.
        assertEquals(listOf("a"), record.cycleEntries(record.credential("rn")!!).map { it.id })
        record = record.renewing("rn", DayKey(2029, 6, 30))
        assertEquals(2, record.entries("rn").size)
        assertEquals(DayKey(2029, 6, 30), record.credential("rn")!!.expires)
        record = record.deleting("rn")
        assertNull(record.credential("rn"))
        assertTrue(record.ceEntries.isEmpty())
    }

    @Test
    fun theNextDayCard() {
        var record = NurseToolsRecord().savingHardShift(HardShiftEntry(today.adding(-1), listOf("shaken"), ""))
        assertTrue(record.showsHardShiftCard(today))
        assertFalse(record.showsHardShiftCard(today.adding(1)))
        assertFalse(record.showsHardShiftCard(today.adding(-1)))
        record = record.copy(hardShiftCardDismissed = today)
        assertFalse(record.showsHardShiftCard(today))
        assertEquals(listOf("Sad", "Shaken", "Numb", "Angry", "Guilty", "Exhausted", "OK, actually"), HardShiftFeeling.entries.map { it.label })
    }

    @Test
    fun savingAgainTheSameDayKeepsWhatWasWritten() {
        var record = NurseToolsRecord().savingHardShift(HardShiftEntry(today, listOf("sad", "numb"), "Lost a patient in bed 4"))
        // A second pass with nothing chosen or written keeps both.
        record = record.savingHardShift(HardShiftEntry(today, emptyList(), "  "))
        assertEquals(listOf(HardShiftEntry(today, listOf("sad", "numb"), "Lost a patient in bed 4")), record.hardShifts)
        // New feelings replace the old ones; the note stays.
        record = record.savingHardShift(HardShiftEntry(today, listOf("ok"), ""))
        assertEquals(listOf(HardShiftEntry(today, listOf("ok"), "Lost a patient in bed 4")), record.hardShifts)
        // A new note replaces the old one; another day is its own entry.
        record = record.savingHardShift(HardShiftEntry(today, emptyList(), "Talked to my charge nurse"))
        record = record.savingHardShift(HardShiftEntry(today.adding(1), emptyList(), ""))
        assertEquals(HardShiftEntry(today, listOf("ok"), "Talked to my charge nurse"), record.hardShifts.first())
        assertEquals(2, record.hardShifts.size)
    }
}
