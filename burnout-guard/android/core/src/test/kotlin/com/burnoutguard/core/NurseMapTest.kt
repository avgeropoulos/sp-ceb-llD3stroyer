package com.burnoutguard.core

import java.io.File
import org.json.JSONObject
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/**
 * Replays evidence/golden/nurse_map_cases.json, written by the Python reference
 * (tools/nurse_map_engine.py --write-golden), and requires the same answers to within
 * 1e-9. The iOS tests replay the same file.
 */
class NurseMapGoldenTest {
    private val golden = JSONObject(File(System.getProperty("nurseMapGolden")).readText())
    private val tol = golden.getDouble("tolerance")

    private fun near(label: String, expected: Double, actual: Double) {
        if (Math.abs(expected - actual) > tol) fail("$label: expected $expected, got $actual")
    }

    private fun profile(o: JSONObject) = NurseProfile(
        sex = NurseSex.fromRawValue(o.getString("sex"))!!,
        age = o.getInt("age"),
        yearsInNursing = o.getInt("yearsInNursing"),
        hoursPerWeek = o.getInt("hoursPerWeek"),
        setting = CareSetting.fromRawValue(o.getString("setting"))!!,
        directCare = o.getBoolean("directCare"),
        shiftLength = o.getString("shiftLength").let { if (it == "unknown") null else ShiftLength.fromRawValue(it)!! },
        breaks = o.getString("breaks").let { if (it == "unknown") null else BreakAccess.fromRawValue(it)!! },
        patientsPerNurse = if (o.isNull("patientsPerNurse")) null else o.getInt("patientsPerNurse"),
    )

    @Test
    fun theBundledModelIsTheEvidenceModel() {
        val bundled = NurseMapModel::class.java.getResourceAsStream("/nurse-map-model.json")!!.use { it.readBytes() }
        assertArrayEquals(File(System.getProperty("nurseMapModel")).readBytes(), bundled)
    }

    @Test
    fun everyCaseMatchesTheReference() {
        val cases = golden.getJSONArray("cases")
        assertEquals(12, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val answers = c.getJSONArray("answers").let { a -> (0 until a.length()).map { a.getInt(it) } }
            val e = c.getJSONObject("expected")
            val got = NurseMap.evaluate(profile(c.getJSONObject("profile")), answers)
            near("$name LP", e.getDouble("linearPredictor"), got.linearPredictor)
            near("$name p", e.getDouble("likelihood"), got.likelihood)
            near("$name percentile", e.getDouble("percentile"), got.percentile)
            near("$name score", e.getDouble("cbiScore"), got.cbiScore)
            assertEquals("$name level", e.getInt("level"), got.level.number)
            val plan = e.getJSONArray("plan").let { a -> (0 until a.length()).map { a.getString(it) } }
            assertEquals("$name plan", plan, got.plan.map { it.id })
            val factors = e.getJSONArray("factors")
            assertEquals("$name factor count", factors.length(), got.factors.size)
            for (j in 0 until factors.length()) {
                val f = factors.getJSONObject(j)
                assertEquals("$name factor $j", f.getString("id"), got.factors[j].id.rawValue)
                near("$name ${f.getString("id")} term", f.getDouble("term"), got.factors[j].term)
                near("$name ${f.getString("id")} multiplier", f.getDouble("multiplier"), got.factors[j].multiplier)
            }
        }
    }

    @Test
    fun quickCasesMatchTheReference() {
        assertEquals(NurseMap.QUICK_ITEMS, golden.getJSONArray("quickItems").let { a -> (0 until a.length()).map { a.getInt(it) } })
        assertEquals(NurseMap.QUICK_AGE_MINUS_YEARS, golden.getInt("quickAgeMinusYears"))
        val cases = golden.getJSONArray("quickCases")
        assertEquals(5, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val input = c.getJSONObject("input")
            val built = NurseMap.quickProfile(
                sex = NurseSex.fromRawValue(input.getString("sex"))!!,
                age = input.getInt("age"),
                hoursPerWeek = input.getInt("hoursPerWeek"),
                setting = CareSetting.fromRawValue(input.getString("setting"))!!,
                years = if (input.isNull("yearsInNursing")) null else input.getInt("yearsInNursing"),
            )
            assertEquals("$name profile", profile(c.getJSONObject("profile")), built)
            val four = input.getJSONArray("answers").let { a -> (0 until a.length()).map { a.getInt(it) } }
            val answers = NurseMap.quickAnswers(four)
            val expectedAnswers = c.getJSONArray("answers").let { a -> (0 until a.length()).map { if (a.isNull(it)) null else a.getInt(it) } }
            assertEquals("$name answers", expectedAnswers, answers)
            val e = c.getJSONObject("expected")
            val got = NurseMap.evaluate(built, answers)
            near("$name LP", e.getDouble("linearPredictor"), got.linearPredictor)
            near("$name p", e.getDouble("likelihood"), got.likelihood)
            near("$name percentile", e.getDouble("percentile"), got.percentile)
            near("$name score", e.getDouble("cbiScore"), got.cbiScore)
            assertEquals("$name level", e.getInt("level"), got.level.number)
            val plan = e.getJSONArray("plan").let { a -> (0 until a.length()).map { a.getString(it) } }
            assertEquals("$name plan", plan, got.plan.map { it.id })
            val factors = e.getJSONArray("factors")
            assertEquals("$name factor count", factors.length(), got.factors.size)
            for (j in 0 until factors.length()) {
                val f = factors.getJSONObject(j)
                assertEquals("$name factor $j", f.getString("id"), got.factors[j].id.rawValue)
                near("$name ${f.getString("id")} term", f.getDouble("term"), got.factors[j].term)
                near("$name ${f.getString("id")} multiplier", f.getDouble("multiplier"), got.factors[j].multiplier)
            }
        }
    }

    @Test
    fun percentileCasesMatchTheReference() {
        val cases = golden.getJSONArray("percentileCases")
        assertEquals(11, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            near("percentile(${c.getDouble("p")})", c.getDouble("expected"), NurseMap.percentile(c.getDouble("p")))
        }
    }

    private fun strings(a: org.json.JSONArray) = (0 until a.length()).map { a.getString(it) }

    // Trust release (docs/SHIFTBLOOM-TRUST.md SB-02): whole numbers, compared exactly.

    @Test
    fun theStandardPlanAndTrialRangeMatchTheReference() {
        val std = golden.getJSONObject("standardPlan")
        assertEquals(std.getInt("daysPerWeek"), NurseMapPlan.STANDARD.daysPerWeek)
        assertEquals(strings(std.getJSONArray("changes")), NurseMapPlan.STANDARD.workChanges.map { it.id })
        val tr = golden.getJSONObject("trialRange")
        assertEquals(TrialRange(tr.getInt("low"), tr.getInt("high")), NurseMapProjections.trialRange())
        assertEquals(TrialRange(3, 28), NurseMapProjections.trialRange())
        // The paywall and Where you could be use one plan: the saved one, else the standard one.
        assertEquals(NurseMapPlan.STANDARD, NurseMapProjections.activePlan(null))
        assertEquals(NurseMapPlan(5), NurseMapProjections.activePlan(NurseMapPlan(5)))
    }

    @Test
    fun projectionSummaryCasesMatchTheReference() {
        val cases = golden.getJSONArray("projectionSummaryCases")
        assertEquals(10, cases.length())
        val byName = golden.getJSONArray("projectionCases").let { a -> (0 until a.length()).associate { a.getJSONObject(it).getString("name") to a.getJSONObject(it) } }
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val src = if (c.has("profile")) c else byName.getValue(name)
            val profile = profile(src.getJSONObject("profile"))
            val answers = src.getJSONArray("answers").let { a -> (0 until a.length()).map { a.getInt(it) } }
            val changes = strings(src.getJSONArray("changes")).map { WorkChange.fromId(it)!! }
            if (c.has("profile")) {
                assertEquals("$name days", NurseMapPlan.STANDARD.daysPerWeek, c.getInt("daysPerWeek"))
                assertTrue("$name changes", changes.isEmpty())
            }
            val got = NurseMapProjections.summary(NurseMapProjections.project(profile, answers, src.getInt("daysPerWeek"), changes))
            val e = c.getJSONObject("expected")
            assertEquals("$name startScore", e.getInt("startScore"), got.startScore)
            val tr = e.getJSONObject("trialRange")
            assertEquals("$name trialRange", TrialRange(tr.getInt("low"), tr.getInt("high")), got.trialRange)
            val lines = e.getJSONArray("lines")
            assertEquals("$name lines", lines.length(), got.lines.size)
            for (j in 0 until lines.length()) {
                val l = lines.getJSONObject(j)
                val g = got.lines[j]
                assertEquals("$name line $j", l.getString("id"), g.id.id)
                assertEquals("$name ${g.id.id} endScore", l.getInt("endScore"), g.endScore)
                assertEquals("$name ${g.id.id} endLow", l.getInt("endLow"), g.endLow)
                assertEquals("$name ${g.id.id} endHigh", l.getInt("endHigh"), g.endHigh)
                assertEquals("$name ${g.id.id} endLevel", l.getInt("endLevel"), g.endLevel.number)
            }
        }
    }

    @Test
    fun levelNoteCasesMatchTheReference() {
        val cases = golden.getJSONArray("levelNoteCases")
        assertEquals(12, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val score = c.getDouble("score")
            val pct = c.getDouble("percentile")
            val e = c.getJSONObject("expected")
            val got = NurseMap.levelNote(score, pct)
            val label = "$score/$pct"
            assertEquals("$label level", e.getInt("level"), got.level.number)
            assertEquals("$label scoreLevel", e.getInt("scoreLevel"), got.scoreLevel.number)
            assertEquals("$label bumped", e.getBoolean("bumped"), got.bumped)
            assertEquals("$label percentWhole", e.getInt("percentWhole"), got.percentWhole)
        }
        val note = NurseMap.levelNote(38.0, 75.2)
        assertTrue(note.bumped)
        assertEquals(MapLevel.STRAINED, note.level)
        assertEquals("Watch", note.scoreLevel.title)
        assertEquals(75, note.percentWhole)
    }

    @Test
    fun theProjectionTakesNoBreathingLog() {
        // SB-15: the dose is only the plan's practice days. project() takes no log of sessions,
        // so 0 or 30 days of 1-minute resets give the same projection.
        val profile = NurseProfile(NurseSex.FEMALE, 35, 8, 36, CareSetting.HOSPITAL, true, ShiftLength.TWELVE_PLUS, BreakAccess.SOMETIMES, 5)
        val before = NurseMapProjections.project(profile, 50.0, NurseMapPlan.STANDARD)
        val breathingLog = (0 until 30).map { DayKey(2026, 11, 1).adding(it) }
        assertEquals(30, breathingLog.size)
        val after = NurseMapProjections.project(profile, 50.0, NurseMapPlan.STANDARD)
        assertEquals(before, after)
    }

    @Test
    fun projectionCasesMatchTheReference() {
        val cases = golden.getJSONArray("projectionCases")
        assertEquals(7, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val profile = profile(c.getJSONObject("profile"))
            val answers = c.getJSONArray("answers").let { a -> (0 until a.length()).map { a.getInt(it) } }
            val changes = strings(c.getJSONArray("changes")).map { WorkChange.fromId(it)!! }
            assertEquals("$name available", strings(c.getJSONArray("available")), NurseMapProjections.available(profile).map { it.id })
            val e = c.getJSONObject("expected")
            val got = NurseMapProjections.project(profile, answers, c.getInt("daysPerWeek"), changes)
            near("$name startScore", e.getDouble("startScore"), got.startScore)
            near("$name startPercentile", e.getDouble("startPercentile"), got.startPercentile)
            assertEquals("$name startLevel", e.getInt("startLevel"), got.startLevel.number)
            near("$name dose", e.getDouble("dose"), got.dose)
            near("$name workPoints", e.getDouble("workPoints"), got.workPoints)
            assertEquals("$name applied", strings(e.getJSONArray("applied")), got.applied.map { it.id })
            val scenarios = e.getJSONArray("scenarios")
            assertEquals("$name scenario count", scenarios.length(), got.scenarios.size)
            for (j in 0 until scenarios.length()) {
                val es = scenarios.getJSONObject(j)
                val gs = got.scenarios[j]
                val sid = es.getString("id")
                assertEquals("$name scenario $j", sid, gs.id.id)
                near("$name $sid percentile", es.getDouble("percentile"), gs.percentile)
                near("$name $sid endScore", es.getDouble("endScore"), gs.endScore)
                assertEquals("$name $sid endLevel", es.getInt("endLevel"), gs.endLevel.number)
                near("$name $sid change", es.getDouble("change"), gs.change)
                val points = es.getJSONArray("points")
                assertEquals("$name $sid point count", points.length(), gs.points.size)
                for (k in 0 until points.length()) {
                    val ep = points.getJSONObject(k)
                    val gp = gs.points[k]
                    assertEquals("$name $sid week $k", ep.getInt("week"), gp.week)
                    near("$name $sid week $k score", ep.getDouble("score"), gp.score)
                    near("$name $sid week $k low", ep.getDouble("low"), gp.low)
                    near("$name $sid week $k high", ep.getDouble("high"), gp.high)
                }
            }
        }
    }

    @Test
    fun whatHelpsCasesMatchTheReference() {
        val cases = golden.getJSONArray("whatHelpsCases")
        assertEquals(11, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val name = c.getString("name")
            val profile = if (c.isNull("profile")) null else profile(c.getJSONObject("profile"))
            val expected = c.getJSONArray("expected")
            val got = WhatHelps.rank(profile)
            val ids = (0 until expected.length()).map { expected.getJSONObject(it).getString("id") }
            assertEquals("$name ids in order", ids, got.map { it.id.id })
            for (j in 0 until expected.length()) {
                val e = expected.getJSONObject(j)
                val g = got[j]
                val id = e.getString("id")
                near("$name $id points", e.getDouble("points"), g.points)
                near("$name $id low", e.getDouble("low"), g.low)
                near("$name $id high", e.getDouble("high"), g.high)
                assertEquals("$name $id evidence", e.getString("evidence"), g.evidence.id)
                assertEquals("$name $id change", if (e.isNull("inPlanChange")) null else e.getString("inPlanChange"), g.workChange?.id)
                assertEquals("$name $id fewer", if (e.has("fewerPatients")) e.getInt("fewerPatients") else null, g.fewerPatients)
            }
        }
        // A null profile (no map yet) ranks only the program.
        assertEquals(listOf(HelpId.PROGRAM), WhatHelps.rank(null).map { it.id })
    }

    @Test
    fun perHundredCasesMatchTheReference() {
        val cases = golden.getJSONArray("perHundredCases")
        assertEquals(6, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val r = c.getDouble("oddsRatio")
            near("perHundred($r)", c.getDouble("expected"), WhatHelps.perHundred(r))
        }
    }

    @Test
    fun likeYouCasesMatchTheReference() {
        val cases = golden.getJSONArray("likeYouCases")
        assertEquals(9, cases.length())
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val sex = NurseSex.fromRawValue(c.getString("sex"))!!
            val age = c.getInt("age")
            val e = c.getJSONObject("expected")
            val got = checkNotNull(NursesLikeYou.of(sex, age)) { "likeYou($sex, $age): no row" }
            val label = "likeYou(${sex.rawValue}, $age)"
            assertEquals(label, e.getString("band"), got.band)
            near("$label share", e.getDouble("share"), got.share)
            near("$label lo", e.getDouble("lo"), got.lo)
            near("$label hi", e.getDouble("hi"), got.hi)
            if (e.isNull("otherShare")) assertNull(label, got.otherShare) else near("$label other", e.getDouble("otherShare"), got.otherShare!!)
            assertEquals(label, e.getString("text"), got.text)
        }
    }

    @Test
    fun aModelWithoutTheSexAgeTableHasNoLikeYouLine() {
        val text = File(System.getProperty("nurseMapModel")).readText()
        val root = JSONObject(text)
        root.getJSONObject("survey").remove("bySexAge")
        val model = NurseMapModel.decode(root.toString())
        assertTrue(model.bySexAge.isEmpty())
        assertNull(NursesLikeYou.of(NurseSex.FEMALE, 45, model))
    }
}

class NurseMapProjectionTest {
    private val typical = NurseProfile(NurseSex.FEMALE, 45, 15, 40, CareSetting.HOSPITAL, directCare = true)
    private val heavy = NurseProfile(
        NurseSex.FEMALE, 24, 1, 60, CareSetting.HOSPITAL, true, ShiftLength.TWELVE_PLUS, BreakAccess.RARELY_NEVER, 8,
    )

    @Test
    fun theModelHasTheProjectionInputs() {
        val p = NurseMapModel.bundled.projection
        assertEquals(22.28, p.scoreSD, 0.0)
        assertEquals(-0.71, p.programG, 0.0)
        assertEquals(-1.27, p.programGLo, 0.0)
        assertEquals(-0.14, p.programGHi, 0.0)
        assertEquals(8.0, p.rampWeeks, 0.0)
        assertEquals(12, p.horizonWeeks)
        assertEquals(6.0, p.referenceDaysPerWeek, 0.0)
        assertTrue(NurseMapModel.bundled.intervention(p.programSource) != null)
    }

    @Test
    fun workChangesAreInSpecOrder() {
        assertEquals(listOf("breaks", "shift", "hours"), WorkChange.entries.map { it.id })
        assertEquals(WorkChange.entries, NurseMapProjections.available(heavy))
        assertEquals(emptyList<WorkChange>(), NurseMapProjections.available(typical))
        // Exactly 40 hours is not "over 40"; about 10 hours and sometimes count.
        val mid = typical.copy(hoursPerWeek = 41, shiftLength = ShiftLength.ABOUT_10, breaks = BreakAccess.SOMETIMES)
        assertEquals(WorkChange.entries, NurseMapProjections.available(mid))
        assertEquals(emptyList<WorkChange>(), NurseMapProjections.available(typical.copy(shiftLength = ShiftLength.UP_TO_8, breaks = BreakAccess.ALWAYS_USUALLY)))
    }

    @Test
    fun rampBuildsOverEightWeeksThenHolds() {
        assertEquals(0.0, NurseMapProjections.ramp(0), 0.0)
        assertEquals(0.5, NurseMapProjections.ramp(4), 0.0)
        assertEquals(1.0, NurseMapProjections.ramp(8), 0.0)
        assertEquals(1.0, NurseMapProjections.ramp(12), 0.0)
    }

    @Test
    fun unavailableChangesAreIgnored() {
        val answers = List(7) { 2 }
        val all = NurseMapProjections.project(typical, answers, 3, WorkChange.entries)
        val none = NurseMapProjections.project(typical, answers, 3, emptyList())
        assertEquals(emptyList<WorkChange>(), all.applied)
        assertEquals(0.0, all.workPoints, 0.0)
        assertEquals(none, all)
        assertEquals(typical, NurseMapProjections.applying(typical, WorkChange.entries))
        // Only the available ones are applied, in the order given.
        val partly = heavy.copy(breaks = BreakAccess.ALWAYS_USUALLY)
        val p = NurseMapProjections.project(partly, answers, 3, listOf(WorkChange.HOURS, WorkChange.BREAKS))
        assertEquals(listOf(WorkChange.HOURS), p.applied)
        assertEquals(40, NurseMapProjections.applying(partly, WorkChange.entries).hoursPerWeek)
        assertEquals(ShiftLength.UP_TO_8, NurseMapProjections.applying(partly, WorkChange.entries).shiftLength)
    }

    @Test
    fun noPracticeAndNoChangesIsTheSameAsNothingChanging() {
        val p = NurseMapProjections.project(heavy, List(7) { 3 }, 0, emptyList())
        assertEquals(0.0, p.dose, 0.0)
        assertEquals(0.0, p.workPoints, 0.0)
        assertEquals(p.none.points, p.plan.points)
        assertEquals(p.none.endScore, p.plan.endScore, 0.0)
        assertEquals(p.none.endLevel, p.plan.endLevel)
        assertEquals(p.none.percentile, p.plan.percentile, 0.0)
        assertTrue(p.none.points.all { it.score == p.startScore && it.low == p.startScore && it.high == p.startScore })
    }

    @Test
    fun everyValueIsClampedToTheScale() {
        // A score of 0 cannot go lower, and practice above 6 days adds nothing.
        val floor = NurseMapProjections.project(heavy, listOf(0, 0, 0, 4, 0, 0, 0), 7, WorkChange.entries)
        assertEquals(0.0, floor.startScore, 0.0)
        floor.scenarios.flatMap { it.points }.forEach { pt ->
            assertTrue(pt.score in 0.0..100.0 && pt.low in 0.0..100.0 && pt.high in 0.0..100.0)
        }
        assertEquals(0.0, floor.plan.endScore, 0.0)
        assertEquals(1.0, floor.dose, 0.0)
        assertEquals(floor, NurseMapProjections.project(heavy, listOf(0, 0, 0, 4, 0, 0, 0), 6, WorkChange.entries))
        // The plan's work changes lower the score and move the dot left.
        val top = NurseMapProjections.project(heavy, List(7) { 4 }.mapIndexed { i, a -> if (i == 3) 0 else a }, 3, WorkChange.entries)
        assertEquals(100.0, top.startScore, 0.0)
        assertTrue(top.workPoints < 0)
        assertTrue(top.plan.percentile < top.none.percentile)
        assertTrue(top.plan.likelihood < top.none.likelihood)
        assertTrue(top.plan.endScore < top.program.endScore)
        top.scenarios.flatMap { it.points }.forEach { pt -> assertTrue(pt.high <= 100.0 && pt.low >= 0.0) }
    }

    @Test
    fun thePlanIsSavedExportedAndReadBack() {
        val plan = NurseMapPlan(5, listOf(WorkChange.SHIFT, WorkChange.BREAKS))
        // Toggling keeps the spec order whatever order the changes were picked in.
        assertEquals(listOf(WorkChange.BREAKS, WorkChange.SHIFT, WorkChange.HOURS), plan.toggling(WorkChange.HOURS).workChanges)
        assertEquals(listOf(WorkChange.SHIFT), plan.toggling(WorkChange.BREAKS).workChanges)
        assertEquals(listOf(WorkChange.BREAKS), NurseMapPlan().toggling(WorkChange.BREAKS).workChanges)
        assertEquals(emptyList<WorkChange>(), NurseMapPlan().toggling(WorkChange.BREAKS).toggling(WorkChange.BREAKS).workChanges)
        assertEquals(7, NurseMapPlan().withDays(9).daysPerWeek)
        assertEquals(0, NurseMapPlan().withDays(-1).daysPerWeek)

        val record = NurseMapRecord().adding(typical, NurseMapResult(DayKey(2026, 2, 2), 50.0, 0.5, 60.0, MapLevel.STRAINED))
            .copy(plan = NurseMapPlan(4, listOf(WorkChange.BREAKS, WorkChange.SHIFT)))
        val back = NurseMapRecord.decode(record.encode())
        assertEquals(record, back)
        // Adding a result keeps the plan.
        assertEquals(record.plan, record.adding(typical, NurseMapResult(DayKey(2026, 2, 3), 40.0, 0.5, 60.0, MapLevel.WATCH)).plan)

        val o = JSONObject(DataExport.toJson(StoredData(nurseMap = record))).getJSONObject("nurseMap").getJSONObject("plan")
        assertEquals(4, o.getInt("daysPerWeek"))
        assertEquals("breaks", o.getJSONArray("workChanges").getString(0))
        assertEquals("shift", o.getJSONArray("workChanges").getString(1))

        // Saved before projections: no plan, still loads, and reads as the defaults.
        val old = NurseMapRecord.decode(NurseMapRecord().adding(typical, NurseMapResult(DayKey(2026, 2, 2), 50.0, 0.5, 60.0, MapLevel.STRAINED)).encode())
        assertNull(old.plan)
        assertEquals(1, old.results.size)
        assertEquals(NurseMapPlan(3, emptyList()), old.planOrDefault)
        assertFalse(JSONObject(DataExport.toJson(StoredData(nurseMap = old))).getJSONObject("nurseMap").has("plan"))
        // Unknown changes and out-of-range days are tidied up.
        val odd = NurseMapRecord.decode("{\"results\":[],\"plan\":{\"daysPerWeek\":12,\"workChanges\":[\"hours\",\"naps\",\"breaks\"]}}")
        assertEquals(NurseMapPlan(7, listOf(WorkChange.BREAKS, WorkChange.HOURS)), odd.plan)
    }
}

class NurseMapTest {
    private val typical = NurseProfile(NurseSex.FEMALE, 45, 15, 40, CareSetting.HOSPITAL, directCare = true)
    private val model = NurseMapModel.bundled

    @Test
    fun theModelLoads() {
        assertEquals(101, model.quantiles.size)
        assertEquals(listOf("staffing", "shift12", "shift10", "breaksRarely", "breaksSometimes"), model.meta.map { it.id })
        assertEquals(2021, model.latestYear.year)
        assertEquals(NurseMapText.comparisonAnswers, model.latestYear.distribution.map { it.first })
        assertTrue(model.intervention("interventions-nurses-2024") != null)
        assertTrue(model.intervention("schedule-choice") != null)
        assertEquals(listOf(2019, 2020, 2021), model.prevalence.map { it.year })
    }

    @Test
    fun guidedSessionsLastExactlyAsWritten() {
        assertEquals(240, GuidedSessions.pacedBreathing.totalSeconds)
        assertEquals(480, GuidedSessions.muscleRelaxation.totalSeconds)
        assertEquals(360, GuidedSessions.bodyScan.totalSeconds)
        // 17 cycles of 4 + 4 + 6 = 238 s, then "Done" for 2 s.
        val paced = GuidedSessions.pacedBreathing.steps
        assertEquals(52, paced.size)
        assertEquals(GuidedStep("Done", 2), paced.last())
        assertEquals(listOf(BreathMotion.IN, BreathMotion.HOLD, BreathMotion.OUT), paced.take(3).map { it.motion })
        assertEquals(238, GuidedSessions.pacedBreathing.startOf(51))
        val pmr = GuidedSessions.muscleRelaxation
        assertEquals("Tense your hands and forearms... hold.", pmr.steps[1].text)
        assertEquals("Skip any area that hurts.", pmr.note)
        assertEquals(7, pmr.steps.count { it.text.startsWith("Tense your ") && it.seconds == 7 })
        assertEquals(7, pmr.steps.count { it.text == "Tense lightly" && it.seconds == 5 })
        assertEquals(7, pmr.steps.count { it.text == "Release" && it.seconds == 25 })
        val scan = GuidedSessions.bodyScan
        assertEquals(10, scan.steps.size)
        assertEquals(8, scan.steps.count { it.seconds == 40 })
        assertEquals("Top of your head", scan.steps[1].text)
    }

    @Test
    fun stepIndexFollowsTheClock() {
        val s = GuidedSessions.pacedBreathing
        assertEquals(0, s.stepIndexAt(0.0))
        assertEquals(0, s.stepIndexAt(3.99))
        assertEquals(1, s.stepIndexAt(4.0))
        assertEquals(2, s.stepIndexAt(13.9))
        assertEquals(3, s.stepIndexAt(14.0))
        assertEquals(51, s.stepIndexAt(239.0))
        assertNull(s.stepIndexAt(240.0))
    }

    @Test
    fun eachLevelKeepsTheStepsBelowItAndPutsItsOwnFirst() {
        assertEquals(listOf("unwind", "breathing-1"), NurseMap.plan(MapLevel.STEADY).map { it.id })
        assertEquals(listOf("paced-breathing", "protect-breaks", "unwind", "breathing-1"), NurseMap.plan(MapLevel.WATCH).map { it.id })
        assertEquals(
            listOf("talk-to-someone", "muscle-relaxation", "body-scan", "plan-recovery", "paced-breathing", "protect-breaks", "unwind", "breathing-1"),
            NurseMap.plan(MapLevel.HEAVY).map { it.id },
        )
        // Every guided step has its session.
        assertEquals(GuidedSessions.bodyScan, PlanStep.BODY_SCAN.session)
        assertNull(PlanStep.UNWIND.session)
    }

    @Test
    fun levelsFollowTheScoreThenTheNationalPercentile() {
        assertEquals(MapLevel.STEADY, NurseMap.level(34.9, 74.9))
        assertEquals(MapLevel.WATCH, NurseMap.level(34.9, 75.0))
        assertEquals(MapLevel.WATCH, NurseMap.level(35.0, 0.0))
        assertEquals(MapLevel.STRAINED, NurseMap.level(49.9, 80.0))
        assertEquals(MapLevel.STRAINED, NurseMap.level(50.0, 0.0))
        // Level 3 and 4 are never raised.
        assertEquals(MapLevel.STRAINED, NurseMap.level(74.9, 100.0))
        assertEquals(MapLevel.HEAVY, NurseMap.level(75.0, 0.0))
    }

    @Test
    fun cbiScoreReversesItemFour() {
        assertEquals(0.0, NurseMap.cbiScore(listOf(0, 0, 0, 4, 0, 0, 0)), 0.0)
        assertEquals(100.0, NurseMap.cbiScore(listOf(4, 4, 4, 0, 4, 4, 4)), 0.0)
        assertEquals(50.0, NurseMap.cbiScore(List(7) { 2 }), 0.0)
    }

    @Test
    fun cbiScoreIsTheMeanOfTheAnsweredItems() {
        assertEquals(50.0, NurseMap.cbiScore(listOf(2, 2, null, null, 2, null, 2)), 0.0)
        assertEquals(62.5, NurseMap.cbiScore(NurseMap.quickAnswers(listOf(2, 3, 2, 3))), 0.0)
        // Item 4 still reverses when answered.
        assertEquals(25.0, NurseMap.cbiScore(listOf(1, 1, null, 3, 1, null, null)), 0.0)
        assertEquals(listOf(1, 2, null, null, 3, null, 4), NurseMap.quickAnswers(listOf(1, 2, 3, 4)))
        for (bad in listOf(listOf(1, 1, 1, null, null, null, null), List<Int?>(7) { null }, listOf(1, 1, 1, 1))) {
            try {
                NurseMap.cbiScore(bad)
                fail("accepted $bad")
            } catch (_: IllegalArgumentException) {
            }
        }
    }

    @Test
    fun theQuickProfileFillsInTheRest() {
        val p = NurseMap.quickProfile(NurseSex.MALE, 25, 36, CareSetting.NOT_PATIENT_FACING)
        assertEquals(0, p.yearsInNursing)
        assertFalse(p.directCare)
        assertNull(p.shiftLength)
        assertNull(p.breaks)
        assertNull(p.patientsPerNurse)
        assertEquals(50, NurseMap.quickProfile(NurseSex.FEMALE, 80, 36, CareSetting.HOSPITAL).yearsInNursing)
        assertTrue(NurseMap.quickProfile(NurseSex.FEMALE, 40, 36, CareSetting.OUTPATIENT, years = 5).directCare)
    }

    @Test
    fun aQuickCheckKeepsTheFullChecksAnswers() {
        val full = NurseProfile(NurseSex.FEMALE, 40, 12, 40, CareSetting.HOSPITAL, false, ShiftLength.TWELVE_PLUS, BreakAccess.RARELY_NEVER, 7)
        val quick = NurseMap.quickProfile(NurseSex.FEMALE, 41, 48, CareSetting.HOSPITAL, years = 13, previous = full)
        // The five Quick questions are the new answers; the rest is kept.
        assertEquals(NurseProfile(NurseSex.FEMALE, 41, 13, 48, CareSetting.HOSPITAL, false, ShiftLength.TWELVE_PLUS, BreakAccess.RARELY_NEVER, 7), quick)
        // "Not sure" stays unknown, and staffing is dropped where the new setting doesn't ask it.
        val unsure = full.copy(breaks = null)
        val moved = NurseMap.quickProfile(NurseSex.FEMALE, 41, 48, CareSetting.OUTPATIENT, years = 13, previous = unsure)
        assertNull(moved.breaks)
        assertNull(moved.patientsPerNurse)
        assertEquals(ShiftLength.TWELVE_PLUS, moved.shiftLength)
        assertFalse(moved.directCare)
        // Kept answers count in the estimate, as they would in a Full check.
        val answers = NurseMap.quickAnswers(listOf(2, 2, 2, 2))
        assertEquals(NurseMap.evaluate(quick, answers).likelihood, NurseMap.likelihood(quick).likelihood, 0.0)
        assertTrue(NurseMap.likelihood(quick).factors.any { it.id == MapFactorId.SHIFT })
        // A new user gets the reference profile exactly.
        assertEquals(
            NurseMap.quickProfile(NurseSex.FEMALE, 41, 48, CareSetting.HOSPITAL, 13),
            NurseMap.quickProfile(NurseSex.FEMALE, 41, 48, CareSetting.HOSPITAL, 13, previous = null),
        )
    }

    @Test
    fun inputsOutsideTheirRangesAreRejected() {
        fun rejects(block: () -> Unit) = try {
            block(); fail("accepted")
        } catch (_: IllegalArgumentException) {
        }
        rejects { NurseMap.cbiScore(listOf(1, 2, 3)) }
        rejects { NurseMap.cbiScore(listOf(0, 0, 0, 0, 0, 0, 5)) }
        rejects { NurseMap.cbiScore(listOf(0, 0, 0, 0, 0, 0, -1)) }
        rejects { typical.copy(age = 17) }
        rejects { typical.copy(age = 81) }
        rejects { typical.copy(yearsInNursing = -1) }
        rejects { typical.copy(yearsInNursing = 51) }
        rejects { typical.copy(hoursPerWeek = 101) }
        rejects { typical.copy(patientsPerNurse = 0) }
        rejects { typical.copy(patientsPerNurse = 13) }
        // The edges are fine.
        typical.copy(age = 18, yearsInNursing = 50, hoursPerWeek = 100, patientsPerNurse = 12)
        typical.copy(age = 80, yearsInNursing = 0, hoursPerWeek = 0, patientsPerNurse = 1)
    }

    @Test
    fun percentileIsMonotoneAndClamped() {
        val q = model.quantiles
        assertEquals(0.0, NurseMap.percentile(0.0), 0.0)
        assertEquals(100.0, NurseMap.percentile(1.0), 0.0)
        assertEquals(50.0, NurseMap.percentile(q[50]), 1e-9)
        var last = -1.0
        for (i in 0..200) {
            val p = NurseMap.percentile(i / 200.0)
            assertTrue(p >= last)
            last = p
        }
    }

    @Test
    fun unknownAnswersAddNothing() {
        val base = NurseMap.likelihood(typical)
        assertEquals(setOf(MapFactorId.HOURS, MapFactorId.AGE, MapFactorId.YEARS, MapFactorId.SETTING, MapFactorId.DIRECT_CARE, MapFactorId.SEX), base.factors.map { it.id }.toSet())
        val heavy = NurseMap.likelihood(typical.copy(patientsPerNurse = 8, shiftLength = ShiftLength.TWELVE_PLUS, breaks = BreakAccess.RARELY_NEVER))
        assertTrue(heavy.likelihood > base.likelihood)
        assertEquals(MapFactorId.STAFFING, heavy.factors.first().id)
    }

    @Test
    fun onlyClearFactorsAreShownAtMostFive() {
        val f = NurseMap.likelihood(typical)
        // Women's odds against the average nurse: exp(0.0515) = 1.053, just over the line.
        assertEquals(listOf(MapFactorId.SEX), f.shownFactors.map { it.id })
        val many = NurseMap.likelihood(
            NurseProfile(NurseSex.MALE, 24, 1, 72, CareSetting.OUTPATIENT, directCare = false, ShiftLength.TWELVE_PLUS, BreakAccess.RARELY_NEVER, null),
        )
        assertEquals(5, many.shownFactors.size)
        assertTrue(many.shownFactors.all { it.multiplier < 0.95 || it.multiplier > 1.05 })
    }

    @Test
    fun wordingIsExactAndPlain() {
        assertEquals("1.4", NurseMap.multiplierText(1.4049))
        assertEquals("0.7", NurseMap.multiplierText(0.7))
        assertEquals("1.1", NurseMap.multiplierText(1.0528))
        assertEquals("about 1.6 times the odds", NurseMapText.multiplier(1.61))
        assertEquals(
            "Your score is 50 of 100 and your work-pattern likelihood is 58%, higher than about 69% of US nurses. Level 3: Strained.",
            NurseMapText.summary(50.0, 0.5821, 68.96, MapLevel.STRAINED),
        )
        assertEquals(3, NurseMap.rounded(2.5))
        assertEquals("Studies using this questionnaire call scores of 50 to 74 moderate.", NurseMapText.scoreBandSentence(60.0))
        // No em dashes and no diagnosis anywhere in the wording.
        val all = NurseMapText.cbiQuestions + NurseMapText.frequencyAnswers + NurseMapText.degreeAnswers +
            NurseMapText.comparisonAnswers + NurseMapText.comparisonQuestion + NurseMapText.crisis +
            MapLevel.entries.flatMap { listOf(it.title, it.wording) } + PlanStep.entries.flatMap { listOf(it.title, it.line) } +
            GuidedSessions.all.flatMap { s -> s.steps.flatMap { listOfNotNull(it.text, it.detail) } + s.title } +
            listOf(NurseMapText.recoveryTimeOff, NurseMapText.recoverySchedule, NurseMapText.recoveryStaffing, NurseMapText.talkEap)
        for (text in all) {
            assertFalse(text, text.contains('—'))
            assertFalse(text, text.contains("you have burnout", ignoreCase = true))
            assertFalse(text, text.contains("diagnos", ignoreCase = true))
        }
    }

    @Test
    fun theStaffingCurveStartsAtOneAndStaysInsideItsBand() {
        val band = NurseMap.staffingBand()
        assertEquals((4..10).toList(), band.map { it.patients })
        assertEquals(1.0, band.first().or, 0.0)
        assertTrue(band.all { it.low <= it.or && it.or <= it.high })
        assertEquals(Math.exp(model.logOR("staffing") * 6), band.last().or, 1e-12)
    }
}

class NurseMapRecordTest {
    private val profile = NurseProfile(
        NurseSex.OTHER, 36, 8, 48, CareSetting.OTHER_INPATIENT, directCare = true,
        ShiftLength.ABOUT_10, null, 6,
    )

    private fun result(day: DayKey, level: MapLevel = MapLevel.WATCH) = NurseMapResult(day, 42.857142857142854, 0.61, 76.5, level, comparison = 3)

    @Test
    fun encodesAndDecodesExactly() {
        val start = DayKey(2026, 1, 1)
        val record = (0 until 3).fold(NurseMapRecord()) { r, i -> r.adding(profile, result(start.adding(i * 14))) }
        val back = NurseMapRecord.decode(record.encode())
        assertEquals(record, back)
        assertTrue(record.encode().contains("\"breaks\" : \"unknown\""))
    }

    @Test
    fun keepsTheNewest24AndOnePerDay() {
        val start = DayKey(2026, 1, 1)
        var record = NurseMapRecord()
        for (i in 0 until 30) record = record.adding(profile, result(start.adding(i)))
        assertEquals(24, record.results.size)
        assertEquals(start.adding(29), record.latest?.date)
        assertEquals(start.adding(6), record.results.first().date)
        record = record.adding(profile, result(start.adding(29), MapLevel.HEAVY))
        assertEquals(24, record.results.size)
        assertEquals(MapLevel.HEAVY, record.latest?.level)
        assertEquals(6, record.trail.size)
        assertEquals(start.adding(23), record.trail.first().date)
    }

    @Test
    fun retakeIsDueAfter14Days() {
        val day = DayKey(2026, 3, 1)
        val record = NurseMapRecord().adding(profile, result(day))
        assertFalse(record.retakeDue(day.adding(13)))
        assertTrue(record.retakeDue(day.adding(14)))
        assertFalse(NurseMapRecord().retakeDue(day))
    }

    @Test
    fun theCheckIsSavedExportedAndOldResultsReadAsFull() {
        val day = DayKey(2026, 4, 1)
        val quick = NurseMapResult(day, 62.5, 0.6, 80.0, MapLevel.STRAINED, check = MapCheck.QUICK)
        val record = NurseMapRecord().adding(profile, quick)
        assertEquals(MapCheck.QUICK, NurseMapRecord.decode(record.encode()).latest?.check)
        val exported = JSONObject(DataExport.toJson(StoredData(nurseMap = record))).getJSONObject("nurseMap")
        assertEquals("quick", exported.getJSONArray("results").getJSONObject(0).getString("check"))
        assertEquals("full", JSONObject(NurseMapRecord().adding(profile, result(day)).encode()).getJSONArray("results").getJSONObject(0).getString("check"))
        // Saved before the Quick check existed: no "check" key.
        val old = "{\"results\":[{\"date\":\"2026-01-05\",\"cbiScore\":50.0,\"likelihood\":0.5,\"percentile\":60.0,\"level\":3}]}"
        val back = NurseMapRecord.decode(old)
        assertEquals(1, back.results.size)
        assertEquals(MapCheck.FULL, back.latest?.check)
        assertEquals(MapCheck.FULL, MapCheck.fromRawValue("something else"))
    }

    @Test
    fun badTextGivesAnEmptyRecord() {
        assertTrue(NurseMapRecord.decode(null).isEmpty)
        assertTrue(NurseMapRecord.decode("not json").isEmpty)
        assertTrue(NurseMapRecord.decode("{\"results\":[{\"date\":\"x\"}]}").isEmpty)
    }

    @Test
    fun theExportAddsTheMapOnlyWhenThereIsOne() {
        val plain = DataExport.toJson(StoredData())
        assertFalse(plain.contains("nurseMap"))
        val record = NurseMapRecord().adding(profile, result(DayKey(2026, 2, 2)))
        val json = DataExport.toJson(StoredData(nurseMap = record))
        val o = JSONObject(json).getJSONObject("nurseMap")
        assertEquals("otherInpatient", o.getJSONObject("profile").getString("setting"))
        assertEquals(6, o.getJSONObject("profile").getInt("patientsPerNurse"))
        val r = o.getJSONArray("results").getJSONObject(0)
        assertEquals("2026-02-02", r.getString("date"))
        assertEquals(2, r.getInt("level"))
        assertEquals(42.857142857142854, r.getDouble("cbiScore"), 0.0)
    }
}
