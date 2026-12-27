package com.mixdeck.engine

import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicIntegerArray
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue

/** Heavy work shared over the cores gives the same answers, all of them, and stops when told to. */
class CoresTest {
    @Test fun everythingIsDoneOnce() {
        for (n in listOf(0, 1, 7, 8, 9, 1000)) for (piece in listOf(1, 8, 5000)) {
            val seen = AtomicIntegerArray(maxOf(n, 1))
            Cores.split(n, piece) { { from, to -> for (i in from until to) seen.incrementAndGet(i) } }
            assertTrue((0 until n).all { seen[it] == 1 }, "$n by $piece")
        }
    }

    @Test fun anyFailureStopsTheRest() {
        val done = AtomicInteger()
        assertFailsWith<IllegalStateException> {
            Cores.split(100_000, 1) { { from, _ -> if (from == 50) error("no") else { done.incrementAndGet(); Thread.sleep(0, 1000) } } }
        }
        assertTrue(done.get() < 50_000, "${done.get()} done")
        // The one who asked gave up (a newer song was picked).
        assertFailsWith<InterruptedException> { Cores.split(100_000, 1, { if (it > 0.001f) throw InterruptedException() }) { { _, _ -> Thread.sleep(0, 1000) } } }
    }

    private fun song(sr: Int): ShortArrayPcm {
        val r = Random(3); val n = sr * 40
        val x = FloatArray(n) { i -> val t = i.toDouble() / sr; val b = t % 0.5; (kotlin.math.sin(t * 2 * Math.PI * 220) * 0.2 + kotlin.math.sin(b * 380) * kotlin.math.exp(-b * 12) * 0.5 + r.nextDouble(-0.02, 0.02)).toFloat() }
        return ShortArrayPcm.fromFloats(x, x, sr)
    }

    @Test fun listeningToEverythingAtOnceHearsTheSame() {
        for (sr in listOf(44_100, 48_000, 22_050)) {
            val p = song(sr)
            val a = Analyzer.analyze(p); val f = FeatureExtractor.extract(p, a.bpm)
            val (b, g) = Analyzer.listen(p)
            assertEquals(120.0, b.bpm, 0.1)
            assertEquals(a.bpm, b.bpm); assertEquals(a.firstBeatSec, b.firstBeatSec); assertContentEquals(a.peak, b.peak)
            assertEquals(f.key, g.key); assertEquals(f.energy, g.energy); assertContentEquals(f.timbre, g.timbre)
        }
    }

    @Test fun givingUpStopsTheKeyToo() {
        val p = song(44_100)
        val before = Thread.activeCount()
        assertFailsWith<InterruptedException> { Analyzer.listen(p) { if (it > 0.2f) throw InterruptedException() } }
        assertTrue(Thread.activeCount() <= before + 1, "no threads left behind")
    }
}
