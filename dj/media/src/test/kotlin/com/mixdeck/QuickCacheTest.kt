package com.mixdeck

import com.mixdeck.engine.MusicalKey
import com.mixdeck.engine.TrackProfile
import java.io.File
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class QuickCacheTest {
    private val dir: File = Files.createTempDirectory("quickcache").toFile()
    private val file = File(dir, "quick.json")
    private var now = 1_000_000L
    private val day = 24 * 3600_000L

    private fun profile(id: String) = TrackProfile("yt_$id", "Song $id", "Artist", 121.5, MusicalKey.fromCamelot("8A"), 0.7f, 6.5f,
        floatArrayOf(0.1f, -0.2f, 0.3f), 215.0, -12f)

    @Test fun keepsLooksForAFewDays() {
        val c = QuickCache(file, clock = { now })
        c.put("abc", profile("abc"))
        now += 2 * day
        assertEquals("yt_abc", c.get("abc")?.id)
        now += 2 * day
        assertNull(c.get("abc"), "older than ${QuickCache.TTL_MS / day} days: looked at again")
    }

    @Test fun survivesARestart() {
        QuickCache(file, clock = { now }).put("abc", profile("abc"))
        val p = QuickCache(file, clock = { now + day }).get("abc")!!
        assertEquals(121.5, p.bpm)
        assertEquals(MusicalKey.fromCamelot("8A"), p.key)
        assertEquals(0.7f, p.keyConfidence)
        assertEquals(6.5f, p.energy)
        assertContentEquals(floatArrayOf(0.1f, -0.2f, 0.3f), p.timbre)
        assertEquals(215.0, p.durationSec)
        assertEquals(-12f, p.tuningCents)
        assertEquals("Song abc", p.title)
        assertNull(QuickCache(file, clock = { now + 4 * day }).get("abc"), "expired ones aren't loaded")
    }

    @Test fun unknownEnergyAndKeyRoundTrip() {
        val c = QuickCache(file, clock = { now })
        c.put("x", TrackProfile("yt_x", "X", "", 0.0, null, 0f, Float.NaN, null, 0.0))
        val p = QuickCache(file, clock = { now }).get("x")!!
        assertNull(p.key); assertTrue(p.energy.isNaN()); assertNull(p.timbre)
    }

    @Test fun aBrokenFileIsJustEmpty() {
        file.writeText("{not json")
        val c = QuickCache(file, clock = { now })
        assertNull(c.get("abc"))
        c.put("abc", profile("abc"))
        assertEquals("yt_abc", QuickCache(file, clock = { now }).get("abc")?.id)
    }

    @Test fun anOlderVersionIsIgnored() {
        QuickCache(file, clock = { now }).put("abc", profile("abc"))
        file.writeText(file.readText().replace("\"v\":${QuickCache.VERSION}", "\"v\":${QuickCache.VERSION - 1}"))
        assertNull(QuickCache(file, clock = { now }).get("abc"))
    }

    @Test fun keepsAtMostMaxOldestGoFirst() {
        val c = QuickCache(file, clock = { now })
        for (i in 0..QuickCache.MAX) { now += 1; c.put("v$i", profile("v$i")) }
        assertEquals(QuickCache.MAX, c.size())
        assertNull(c.get("v0"))
        assertEquals("yt_v${QuickCache.MAX}", c.get("v${QuickCache.MAX}")?.id)
    }
}
