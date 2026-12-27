package com.mixdeck.engine

import kotlin.math.floor

/**
 * What happens where in a song, bar by bar: how loud it is, whether drums and bass play, whether
 * someone sings, and which part it is (intro, drop, break, outro …). MIX uses it to leave the old
 * song and enter the new one at the right places; the console draws it under the waveform.
 *
 * Bars are 4 beats, counted from the beat grid's beat 0 (bar 0 starts there). The arrays start at
 * [firstBar] (0 or below, when music plays before beat 0) and hold one value per bar, 0..1.
 */
class SongMap(
    val firstBar: Int,
    /** How loud the bar is next to the song's loud parts (1 = as loud as it gets, 0 = [LOUD_RANGE_DB] below that or less). */
    val loud: FloatArray,
    /** How strongly drums play. */
    val drums: FloatArray,
    /** How much bass there is, next to the song's bass-heavy parts. */
    val bass: FloatArray,
    /** How likely it is that someone sings or raps. */
    val vocals: FloatArray,
    /** The song's parts in order, without gaps, covering every bar. */
    val sections: List<Section>,
) {
    enum class Kind(val label: String) {
        INTRO("Intro"), VERSE("Verse"), BUILD("Build-up"), PEAK("Drop / chorus"), BREAK("Break"), OUTRO("Outro");
    }

    /** One part of the song: bars [start] until [end] (not included). */
    data class Section(val kind: Kind, val start: Int, val end: Int) {
        val bars get() = end - start
    }

    /** One past the last bar. */
    val endBar get() = firstBar + loud.size

    /** The bar the song's outro starts at (it may be several parts, the last one silence), or null without one. */
    val outroStart: Int? get() = sections.takeLastWhile { it.kind == Kind.OUTRO }.firstOrNull()?.start

    fun sectionAt(bar: Int): Section? = sections.firstOrNull { bar >= it.start && bar < it.end }
    fun loudAt(bar: Int) = at(loud, bar)
    fun drumsAt(bar: Int) = at(drums, bar)
    fun bassAt(bar: Int) = at(bass, bar)
    fun vocalsAt(bar: Int) = at(vocals, bar)

    /** The average of [of] over bars [from] until [to]; bars outside the song count as 0. */
    fun mean(of: FloatArray, from: Int, to: Int): Float {
        if (to <= from) return 0f
        var s = 0f
        for (b in from until to) s += at(of, b)
        return s / (to - from)
    }

    private fun at(a: FloatArray, bar: Int): Float = a.getOrElse(bar - firstBar) { 0f }

    companion object {
        const val LOUD_RANGE_DB = 15.0

        /** The bar beat [beat] is in. */
        fun barOf(beat: Double): Int = floor(beat / 4).toInt()
    }
}
