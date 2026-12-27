package com.mixdeck.engine

import java.nio.ShortBuffer

/**
 * Decoded stereo audio for one track. Samples are floats in -1..1.
 * Implementations decide how the data is stored (a ShortArray in tests, an off-heap
 * buffer on the phone so two long songs do not blow the Java heap).
 */
interface Pcm {
    val sampleRate: Int
    val frames: Int
    fun left(frame: Int): Float
    fun right(frame: Int): Float
}

/** Before and after the song its first and last sample go on: it may start or end in the middle of a sound, and silence there would be a step. */
internal fun Pcm.leftAt(frame: Int): Float = if (frames == 0) 0f else left(frame.coerceIn(0, frames - 1))
internal fun Pcm.rightAt(frame: Int): Float = if (frames == 0) 0f else right(frame.coerceIn(0, frames - 1))

/** Interleaved 16-bit stereo held in a ShortArray. */
class ShortArrayPcm(private val data: ShortArray, override val sampleRate: Int) : Pcm {
    override val frames: Int = data.size / 2
    override fun left(frame: Int): Float = data[frame * 2] * (1f / 32768f)
    override fun right(frame: Int): Float = data[frame * 2 + 1] * (1f / 32768f)

    companion object {
        /** Builds a track from separate float channels (handy for tests and synthesised sounds). */
        fun fromFloats(left: FloatArray, right: FloatArray = left, sampleRate: Int): ShortArrayPcm {
            val out = ShortArray(left.size * 2)
            for (i in left.indices) {
                out[i * 2] = toShort(left[i])
                out[i * 2 + 1] = toShort(right[i])
            }
            return ShortArrayPcm(out, sampleRate)
        }

        fun toShort(v: Float): Short = (v.coerceIn(-1f, 1f) * 32767f).toInt().toShort()
    }
}

/**
 * Interleaved 16-bit stereo in blocks, for whole songs in Java's own memory. While Java clears or
 * copies one array nothing can pause it, and when a pause is due every other thread waits for it,
 * the one that plays the music too: with a whole song in one array that's up to 30 ms, in which the
 * sound can run dry.
 */
class BlockPcm private constructor(private val blocks: Array<ShortArray>, override val frames: Int, override val sampleRate: Int) : Pcm {
    override fun left(frame: Int): Float = blocks[frame / BLOCK][frame % BLOCK * 2] * (1f / 32768f)
    override fun right(frame: Int): Float = blocks[frame / BLOCK][frame % BLOCK * 2 + 1] * (1f / 32768f)

    /** Takes a song as it's decoded, piece by piece. */
    class Builder(private val sampleRate: Int) {
        private val blocks = ArrayList<ShortArray>()
        private var size = 0L

        /** Whole frames so far. */
        val frames: Int get() = (size / 2).toInt()

        /** Takes all of [samples], left and right in turn. */
        fun add(samples: ShortBuffer) {
            while (samples.hasRemaining()) {
                val at = (size % (BLOCK * 2)).toInt()
                if (at == 0) { needMemory(BLOCK * 4L); blocks += ShortArray(BLOCK * 2) }
                val n = minOf(samples.remaining(), BLOCK * 2 - at)
                samples.get(blocks.last(), at, n)
                size += n
            }
        }

        fun build() = BlockPcm(blocks.toTypedArray(), frames, sampleRate)
    }

    companion object {
        /** Frames in a block: 4 MB with the array's own header, so that it fills whole regions of Java's heap. */
        const val BLOCK = (4 * 1024 * 1024 - 64) / 4
    }
}

/**
 * Fails here and now when there aren't [bytes] of memory. Whoever takes memory until there's none left takes the
 * last of it from everybody else, too: the sound, the window, Auto DJ and a recording would stop with an error.
 */
fun needMemory(bytes: Long) {
    val r = Runtime.getRuntime()
    fun short() = r.maxMemory() - r.totalMemory() + r.freeMemory() < bytes + SPARE
    if (short()) { r.gc(); if (short()) throw OutOfMemoryError("${bytes shr 20} MB") }
}

/** What it leaves for everybody else: 12 MB. */
private const val SPARE = 12L shl 20
