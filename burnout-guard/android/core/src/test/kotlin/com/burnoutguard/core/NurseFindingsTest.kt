package com.burnoutguard.core

import java.io.File
import java.time.LocalDate
import kotlin.math.roundToInt
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NurseFindingsTest {
    @Test
    fun bundledCopyMatchesEvidence() {
        val evidence = File(System.getProperty("nurseFindings")).readText()
        assertEquals(NurseFindings.decode(evidence), NurseFindings.bundled)
    }

    @Test
    fun findingsAreBalancedSourcedAndPlain() {
        val f = NurseFindings.bundled
        assertTrue(f.good.size >= 5)
        assertTrue(f.hard.size >= 5)
        val all = f.good + f.hard
        assertEquals(all.size, all.map { it.id }.toSet().size)
        all.forEach {
            assertTrue(it.id, it.url.startsWith("https://"))
            assertFalse(it.id, it.detail.contains('—'))
            it.compare.forEach { (_, v) -> assertTrue(it.id, v in 0.0..1.0) }
        }
    }

    @Test
    fun agreesWithTheMapModel() {
        val pandemic = NurseFindings.bundled.hard.first { it.id == "pandemic" }
        val y2021 = NurseMapModel.bundled.latestYear
        assertEquals("${(y2021.high * 100).roundToInt()}%", pandemic.figure)
        assertEquals(y2021.high, pandemic.compare.last().second, 1e-4)
    }

    @Test
    fun ofTheDayAlternatesAndCoversEveryFinding() {
        val f = NurseFindings.bundled
        val start = LocalDate.of(2026, 12, 4)
        val days = (0 until 60).map { f.ofTheDay(DayKey(start.plusDays(it.toLong())))!! }
        assertTrue(days.zipWithNext().all { (a, b) -> a.first != b.first })
        assertEquals(f.good.toSet(), days.filter { it.first }.map { it.second }.toSet())
        assertEquals(f.hard.toSet(), days.filter { !it.first }.map { it.second }.toSet())
        assertNotNull(f.ofTheDay(DayKey(LocalDate.of(1969, 1, 1))))
    }
}
