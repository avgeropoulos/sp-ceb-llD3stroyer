package com.burnoutguard.core

import java.io.File
import java.time.Instant
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

/**
 * Replays evidence/golden/engine_cases.json, written by the Python reference
 * (tools/reference_engines.py), and requires the same answers to within 1e-9.
 * The iOS tests replay the same file.
 */
class EngineGoldenTest {
    private val golden: JSONObject = JSONObject(File(System.getProperty("goldenFile")).readText())
    private val tol = 1e-9

    private fun day(s: String) = DayKey.parse(s)!!

    private fun checkIns(arr: JSONArray): List<CheckIn> = (0 until arr.length()).map { i ->
        val o = arr.getJSONObject(i)
        CheckIn(
            day = day(o.getString("day")),
            sleep = o.getInt("sleep"), energy = o.getInt("energy"), mood = o.getInt("mood"),
            bodySignals = BodySignal.entries.take(o.getInt("signals")).toSet(),
            hadDowntime = o.getBoolean("downtime"),
            recordedAt = Instant.ofEpochSecond(o.getLong("recordedAt")),
            tookLunchBreak = if (o.isNull("lunch")) null else o.getBoolean("lunch"),
        )
    }

    private fun near(label: String, expected: Double, actual: Double) {
        if (Math.abs(expected - actual) > tol) fail("$label: expected $expected, got $actual")
    }

    @Test
    fun strainCoreAndRestMatchForEveryAnswer() {
        val rows = golden.getJSONArray("strainTable")
        assertEquals(5 * 5 * 5 * 4 * 2, rows.length())
        for (i in 0 until rows.length()) {
            val r = rows.getJSONArray(i)
            val c = CheckIn(
                day = DayKey(2026, 1, 1), sleep = r.getInt(0), energy = r.getInt(1), mood = r.getInt(2),
                bodySignals = BodySignal.entries.take(r.getInt(3)).toSet(), hadDowntime = r.getBoolean(4),
            )
            assertEquals("strain $r", r.getDouble(5), c.strain, 0.0)
            assertEquals("core $r", r.getDouble(6), c.coreScore, 0.0)
            assertEquals("rest $r", r.getDouble(7), c.restScore, 0.0)
        }
    }

    @Test
    fun evidenceEffectsMatchReference() {
        val k = golden.getJSONObject("constants")
        assertEquals(k.getDouble("lunchD"), WhatIfEngine.lunchEffect, 0.0)
        assertEquals(k.getDouble("breathingD"), WhatIfEngine.breathingEffect, 0.0)
    }

    @Test
    fun outlookMatchesReference() {
        forEachCase { name, o, cis, today, _, _ ->
            checkOutlook(name, o.getJSONObject("outlook"), OutlookEngine.outlook(cis, today))
        }
    }

    @Test
    fun whatIfMatchesReference() {
        forEachCase { name, o, cis, today, breathing, opts ->
            val cur = if (opts.has("current")) opts.getInt("current") else null
            val tgt = if (opts.has("target")) opts.getInt("target") else null
            checkWhatIf("$name/lunch", o.getJSONObject("lunch"), WhatIfEngine.habit(WhatIfKind.LUNCH, cis, today, currentDays = cur, targetDays = tgt))
            checkWhatIf("$name/breathing", o.getJSONObject("breathing"), WhatIfEngine.habit(WhatIfKind.BREATHING, cis, today, breathingDays = breathing))
            checkWhatIf("$name/downtime", o.getJSONObject("downtime"), WhatIfEngine.downtime(cis, today))
            checkWhatIf("$name/sleep", o.getJSONObject("sleep"), WhatIfEngine.sleep(cis, today))
        }
    }

    private fun forEachCase(block: (String, JSONObject, List<CheckIn>, DayKey, List<DayKey>, JSONObject) -> Unit) {
        val cases = golden.getJSONArray("cases")
        assertTrue(cases.length() >= 10)
        for (i in 0 until cases.length()) {
            val o = cases.getJSONObject(i)
            val bd = o.getJSONArray("breathingDays").let { a -> (0 until a.length()).map { day(a.getString(it)) } }
            block(o.getString("name"), o, checkIns(o.getJSONArray("checkIns")), day(o.getString("today")), bd, o.getJSONObject("options"))
        }
    }

    private fun checkOutlook(name: String, e: JSONObject, a: Outlook) {
        assertEquals("$name remaining", e.getInt("remaining"), a.remaining)
        when (e.getString("status")) {
            "needMoreData" -> {
                a as? Outlook.NeedMoreData ?: fail("$name: expected needMoreData, got $a")
                a as Outlook.NeedMoreData
                assertEquals(e.getInt("have"), a.have)
            }
            "stale" -> assertEquals("$name", day(e.getString("lastDay")), (a as Outlook.Stale).lastDay)
            "needRecentData" -> assertEquals("$name", e.getInt("have"), (a as Outlook.NeedRecentData).have)
            "ready" -> {
                a as? Outlook.Ready ?: fail("$name: expected ready, got $a")
                a as Outlook.Ready
                assertEquals("$name model", e.getString("model"), if (a.model == OutlookModel.DAMPED_TREND) "M1" else "M0")
                near("$name alpha", e.getDouble("alpha"), a.alpha)
                near("$name beta", e.getDouble("beta"), a.beta)
                near("$name sigma", e.getDouble("sigma"), a.sigma)
                near("$name threshold", e.getDouble("threshold"), a.threshold)
                assertEquals(day(e.getString("origin")), a.origin)
                near("$name heavier", e.getDouble("expectedHeavierDays"), a.expectedHeavierDays)
                near("$name usual", e.getDouble("usualHeavierDays"), a.usualHeavierDays)
                near("$name recent", e.getDouble("recentAverage"), a.recentAverage)
                assertEquals("$name level", e.getString("weekLevel"), mapOf(WeekLevel.STEADY to "steady", WeekLevel.BUILDING to "building", WeekLevel.HEAVY_STRETCH to "heavyStretch")[a.weekLevel])
                assertEquals("$name direction", e.getString("direction"), a.direction.name.lowercase())
                val days = e.getJSONArray("days")
                assertEquals(7, a.days.size)
                for (i in 0 until 7) {
                    val d = days.getJSONObject(i)
                    val ad = a.days[i]
                    assertEquals(day(d.getString("day")), ad.day)
                    assertEquals(d.getInt("h"), ad.horizon)
                    near("$name d$i expected", d.getDouble("expected"), ad.expected)
                    near("$name d$i low", d.getDouble("low"), ad.low)
                    near("$name d$i high", d.getDouble("high"), ad.high)
                    near("$name d$i p", d.getDouble("pHeavier"), ad.pHeavier)
                    assertEquals("$name d$i tag", d.getString("tag"), mapOf(DayTag.NONE to "none", DayTag.POSSIBLY_HEAVIER to "possiblyHeavier", DayTag.LIKELY_HEAVIER to "likelyHeavier")[ad.tag])
                }
                if (e.isNull("accuracy")) {
                    assertEquals(null, a.accuracy)
                } else {
                    val acc = e.getJSONObject("accuracy")
                    val aa = a.accuracy!!
                    assertEquals(acc.getInt("evaluated"), aa.evaluated)
                    near("$name typical", acc.getDouble("typicalError"), aa.typicalError)
                    near("$name within10", acc.getDouble("within10"), aa.within10)
                    near("$name baseline", acc.getDouble("baselineError"), aa.baselineError)
                }
            }
            else -> fail("unknown status")
        }
    }

    private fun checkWhatIf(name: String, e: JSONObject, a: WhatIf) {
        when (e.getString("status")) {
            "needMoreData" -> assertEquals(name, WhatIf.NeedMoreData(e.getInt("have"), 10), a)
            "stale" -> assertEquals(name, WhatIf.Stale(day(e.getString("lastDay"))), a)
            "needMoreOfEach" -> assertEquals(name, WhatIf.NeedMoreOfEach(e.getInt("haveWith"), e.getInt("haveWithout"), 5), a)
            "needMoreHistory" -> assertEquals(name, WhatIf.NeedMoreHistory(e.getInt("have"), 14), a)
            "needMoreVariety" -> assertEquals(name, WhatIf.NeedMoreVariety(e.getInt("have"), 3), a)
            "alreadyEveryDay" -> assertEquals(name, WhatIf.AlreadyEveryDay, a)
            "alreadyAtTop" -> assertEquals(name, WhatIf.AlreadyAtTop, a)
            "noClearPattern" -> assertTrue("$name: $a", a is WhatIf.NoClearPattern)
            "ready" -> {
                a as? WhatIf.Ready ?: fail("$name: expected ready, got $a")
                a as WhatIf.Ready
                val src = mapOf(WhatIfSource.RESEARCH to "research", WhatIfSource.RESEARCH_PLUS_YOURS to "researchPlusYours", WhatIfSource.YOURS to "yours")
                assertEquals("$name source", e.getString("source"), src[a.source])
                assertEquals("$name n1", e.getInt("n1"), a.n1)
                assertEquals("$name n0", e.getInt("n0"), a.n0)
                for ((key, value) in listOf(
                    "shift" to a.shift, "shiftLow" to a.shiftLow, "shiftHigh" to a.shiftHigh,
                    "averageNow" to a.averageNow, "averageAfter" to a.averageAfter,
                    "averageAfterLow" to a.averageAfterLow, "averageAfterHigh" to a.averageAfterHigh,
                    "heavierNow" to a.heavierNow, "heavierAfter" to a.heavierAfter,
                )) near("$name $key", e.getDouble(key), value)
                if (e.has("currentDays")) {
                    assertEquals("$name current", e.getInt("currentDays"), a.currentDays)
                    assertEquals("$name target", e.getInt("targetDays"), a.targetDays)
                    assertEquals("$name default", e.getInt("defaultCurrentDays"), a.defaultCurrentDays)
                }
                if (e.has("directShare")) near("$name direct", e.getDouble("directShare"), a.directShare!!)
                if (e.has("k")) near("$name k", e.getDouble("k"), a.sleepStep!!)
            }
            else -> fail("unknown status")
        }
    }
}
