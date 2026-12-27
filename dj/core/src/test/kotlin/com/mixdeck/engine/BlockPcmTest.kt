package com.mixdeck.engine

import java.nio.ShortBuffer
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals

/** A song in blocks sounds like the same song in one piece. */
class BlockPcmTest {
    @Test fun theSameSongInBlocks() {
        val r = Random(5)
        val x = ShortArray(BlockPcm.BLOCK * 5 + 1) { ((it * 31) xor (it shr 7)).toShort() } // two and a half blocks, and half a frame
        val b = BlockPcm.Builder(48000)
        var at = 0
        while (at < x.size) { val n = minOf(1 + r.nextInt(if (r.nextInt(50) == 0) 3_000_000 else 3000), x.size - at); b.add(ShortBuffer.wrap(x, at, n)); at += n }
        val p = b.build(); val one = ShortArrayPcm(x, 48000)
        assertEquals(48000, p.sampleRate); assertEquals(x.size / 2, p.frames); assertEquals(one.frames, p.frames)
        for (i in 0 until p.frames) if (p.left(i) != one.left(i) || p.right(i) != one.right(i)) error("frame $i differs")
    }

    @Test fun nothingAtAll() = assertEquals(0, BlockPcm.Builder(44100).build().frames)
}
