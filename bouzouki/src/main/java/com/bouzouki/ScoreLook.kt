package com.bouzouki

import android.content.Context
import com.bouzouki.core.song.Meter
import com.bouzouki.core.song.MeterGuess
import com.bouzouki.core.song.SongAnalysis

/**
 * How the song's tablature and score look: each course in a colour of its own (the same on 📜 Tablature and 🎼 Score,
 * with a legend of the tuning: "● D ● A ● D"), and what the player chose for a song's score: its metre (kept per
 * song; until chosen, the one [MeterGuess] hears in the line), standard notation over the tab, and the pick's direction (⊓ down, V up) over the notes. All on the phone.
 */
object ScoreLook {
    /** Course colours, lowest course first: dark enough to read on the sheet's paper, and apart from each other. */
    private val COLORS = intArrayOf(
        0xFF1F5FA8.toInt(), // blue
        0xFFC0392B.toInt(), // red
        0xFF2E7D32.toInt(), // green
        0xFF8E44AD.toInt(), // purple
        0xFFD35400.toInt(), // orange
        0xFF00838F.toInt(), // teal
    )

    private val NAMES = listOf("blue", "red", "green", "purple", "orange", "teal")

    fun courseColor(course: Int): Int = COLORS[Math.floorMod(course, COLORS.size)]
    fun courseColorName(course: Int): String = NAMES[Math.floorMod(course, NAMES.size)]

    private fun prefs(c: Context) = c.getSharedPreferences("score", Context.MODE_PRIVATE)

    /** [song]'s metre: the one chosen for it, else the one its line seems to be in. */
    fun meter(c: Context, song: SongAnalysis): Meter = chosenMeter(c, song.id) ?: MeterGuess.of(song).meter

    /** The metre chosen for song [songId], or null while it's guessed. */
    fun chosenMeter(c: Context, songId: String): Meter? = prefs(c).getString("meter_$songId", null)?.let { Meter.of(it) }

    /** Keeps [m] as song [songId]'s metre; null goes back to guessing it. */
    fun setMeter(c: Context, songId: String, m: Meter?) {
        prefs(c).edit().apply { if (m == null) remove("meter_$songId") else putString("meter_$songId", m.name) }.apply()
    }

    fun notation(c: Context) = prefs(c).getBoolean("notation", true)
    fun setNotation(c: Context, on: Boolean) { prefs(c).edit().putBoolean("notation", on).apply() }

    fun strokes(c: Context) = prefs(c).getBoolean("strokes", true)
    fun setStrokes(c: Context, on: Boolean) { prefs(c).edit().putBoolean("strokes", on).apply() }

    /** Chord symbols over the bars (estimated: [com.bouzouki.core.song.ChordSource]). */
    fun chords(c: Context) = prefs(c).getBoolean("chords", true)
    fun setChords(c: Context, on: Boolean) { prefs(c).edit().putBoolean("chords", on).apply() }

    fun colors(c: Context) = prefs(c).getBoolean("colors", true)
    fun setColors(c: Context, on: Boolean) { prefs(c).edit().putBoolean("colors", on).apply() }
}
