@file:OptIn(kotlin.contracts.ExperimentalContracts::class) // alphaTab's API is declared with contracts
package com.bouzouki

import alphaTab.AlphaTabView
import alphaTab.LayoutMode
import alphaTab.PlayerMode
import alphaTab.StaveProfile
import android.app.Activity
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.bouzouki.core.song.AlphaTex
import com.bouzouki.core.song.KeySignature
import com.bouzouki.core.song.ChordSource
import com.bouzouki.core.song.Meter
import com.bouzouki.core.song.SongAnalysis

/**
 * 🎼 Score: the song as alphaTab draws it: standard notation (in the dromos's key signature) over a tab staff with a
 * string per course, bars of the song's metre (chosen here, kept per song) at its tempo, the pick's direction over
 * each note (⊓ down, V up) and each course's notes in its colour ([ScoreLook]), with alphaTab's own player (its
 * built-in sound font) and cursor. Made when it's first shown; [show] gives it a song (the line on screen, as edited).
 * [onLook] is told when the metre or the strokes change, so 📜 Tablature follows.
 */
class ScorePage(private val activity: Activity, private val ui: Ui, private val onLook: () -> Unit = {}) : LinearLayout(activity) {
    private var view: AlphaTabView? = null
    private var shown: SongAnalysis? = null
    private var pending: SongAnalysis? = null
    private val playButton: Button
    private val speedButton: Button
    private val info: TextView
    private val meterButton: Button
    private val notationButton: Button
    private val strokesButton: Button
    private val chordsButton: Button
    private val speeds = listOf(0.5, 0.75, 1.0)
    private var speed = 2

    /** The song's chords ([ChordSource]), worked out after it's shown; written over the bars when 🎸 Chords is on. */
    var chords: ChordSource? = null
        set(v) { if (v !== field) { field = v; if (ScoreLook.chords(activity)) reload() } }

    init {
        orientation = VERTICAL
        playButton = ui.chip("▶ Play the tab") { togglePlay() }
        speedButton = ui.chip("Speed 1×") { cycleSpeed() }
        info = TextView(activity).apply { textSize = 12f; setTextColor(0xFF9FB4CC.toInt()); setPadding(ui.px(6), 0, ui.px(6), 0) }
        meterButton = ui.chip("Metre 4/4") { cycleMeter() }
        notationButton = ui.chip("") { ScoreLook.setNotation(activity, !ScoreLook.notation(activity)); refreshChips(); reload() }
        strokesButton = ui.chip("") { ScoreLook.setStrokes(activity, !ScoreLook.strokes(activity)); refreshChips(); reload(); onLook() }
        chordsButton = ui.chip("") { ScoreLook.setChords(activity, !ScoreLook.chords(activity)); refreshChips(); reload(); onLook() }
        addView(ui.row().apply {
            addView(playButton, ui.weighted(1.4f))
            addView(speedButton, ui.weighted(1f))
            addView(chordsButton, ui.weighted(1f))
        })
        addView(ui.row().apply {
            addView(meterButton, ui.weighted(1.2f))
            addView(notationButton, ui.weighted(1f))
            addView(strokesButton, ui.weighted(1f))
        })
        addView(info)
        refreshChips()
    }

    private fun refreshChips() {
        val s = pending ?: shown
        meterButton.text = if (s == null) "Metre 4/4" else ScoreLook.meter(activity, s).let { m ->
            "Metre ${m.num}/${m.den}" + if (ScoreLook.chosenMeter(activity, s.id) == null) " (auto)" else ""
        }
        notationButton.text = if (ScoreLook.notation(activity)) "🎼 Notes + tab" else "Tab only"
        strokesButton.text = if (ScoreLook.strokes(activity)) "⊓V Strokes" else "No strokes"
        chordsButton.text = if (ScoreLook.chords(activity)) "🎸 Chords" else "No chords"
    }

    /** The next metre for the song shown (auto, 4/4, 2/4, 3/4, 9/4, 9/8, 7/8, then auto again), kept for it. */
    private fun cycleMeter() {
        val s = pending ?: return
        val chosen = ScoreLook.chosenMeter(activity, s.id)
        val m = when {
            chosen == null -> Meter.entries[0]
            chosen.ordinal + 1 < Meter.entries.size -> Meter.entries[chosen.ordinal + 1]
            else -> null
        }
        ScoreLook.setMeter(activity, s.id, m)
        refreshChips()
        reload()
        onLook()
    }

    /** Draws the song again (its look changed). */
    private fun reload() { shown = null; if (isShown) load() }

    private fun cycleSpeed() {
        speed = (speed + 1) % speeds.size
        view?.api?.playbackSpeed = speeds[speed]
        speedButton.text = "Speed ${speeds[speed].toString().removeSuffix(".0")}×"
    }

    /** Shows [song] (null: none) once this page is on screen; again only when it changed. */
    fun show(song: SongAnalysis?) {
        pending = song
        if (isShown) load()
    }

    /** Called when the page comes on screen. */
    fun visible() {
        if (view == null) {
            view = AlphaTabView(activity, null).apply {
                settings.display.staveProfile = StaveProfile.Default // as the alphaTex says: notation and tab, or tab
                settings.display.layoutMode = LayoutMode.Page
                settings.player.playerMode = PlayerMode.EnabledSynthesizer
                settings.player.enableCursor = true
                settings.player.enableUserInteraction = true
            }
            addView(view, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
            view!!.api.playerStateChanged.on { e ->
                activity.runOnUiThread { playButton.text = if (e.state == alphaTab.synth.PlayerState.Playing) "⏸ Pause" else "▶ Play the tab" }
            }
            view!!.api.playbackSpeed = speeds[speed]
        }
        load()
    }

    private fun load() {
        val v = view ?: return
        val s = pending
        if (s === shown) return
        shown = s
        refreshChips()
        if (s == null || s.notes.isEmpty()) { info.text = "Open a song to see its tab here."; return }
        val bpm = AlphaTex.bpm(s)
        val meter = ScoreLook.meter(activity, s)
        val src = chords.takeIf { ScoreLook.chords(activity) }
        val options = AlphaTex.Options(meter, notation = ScoreLook.notation(activity), strokes = ScoreLook.strokes(activity), chords = src)
        val key = s.dromos?.takeIf { options.notation }?.let { d ->
            val k = KeySignature.accidentals(d, s.rootPc)
            "  ·  key: " + when { k > 0 -> "$k♯"; k < 0 -> "${-k}♭"; else -> "no ♯/♭" }
        } ?: ""
        info.text = "${s.notes.size} notes, ${meter.label} at ♩ = ${AlphaTex.quarterTempo(bpm, meter).toInt()}$key. " +
            "Each course in its colour: ${legend(s)}. Tap a note to play from there." +
            (src?.let { if (it.heard) " Chords: estimated from the band." else " Chords: guessed from the melody." } ?: "")
        try {
            render(v, AlphaTex.of(s, bpm, options))
        } catch (t: Throwable) {
            info.text = "alphaTab couldn't show this tab (${t.message})."
        }
    }

    /** "D (blue), A (red), D (green)": the tuning, highest course first, with each course's colour. */
    private fun legend(s: SongAnalysis): String {
        return s.instrument.courses.indices.reversed().joinToString(", ") { c ->
            com.bouzouki.core.Instrument.pitchName(s.instrument.courses[c].openMidi).dropLastWhile { it.isDigit() } + " (" + ScoreLook.courseColorName(c) + ")"
        }
    }

    /** Reads [tex] with alphaTab, colours each note by its course (on the staff and the tab), and draws it. */
    private fun render(v: AlphaTabView, tex: String) {
        val importer = alphaTab.importer.AlphaTexImporter()
        importer.initFromString(tex, v.api.settings)
        val score = importer.readScore()
        if (ScoreLook.colors(activity)) {
            for (track in score.tracks) for (staff in track.staves) for (bar in staff.bars) for (voice in bar.voices)
                for (beat in voice.beats) for (note in beat.notes) {
                    // alphaTab's string 1 is the lowest course, as the song's course 0.
                    val c = ScoreLook.courseColor(note.string.toInt() - 1)
                    val color = alphaTab.model.Color(((c shr 16) and 0xFF).toDouble(), ((c shr 8) and 0xFF).toDouble(), (c and 0xFF).toDouble(), 255.0)
                    note.style = alphaTab.model.NoteStyle().apply {
                        colors.set(alphaTab.model.NoteSubElement.StandardNotationNoteHead, color)
                        colors.set(alphaTab.model.NoteSubElement.GuitarTabFretNumber, color)
                    }
                }
        }
        v.api.renderScore(score)
    }

    private fun togglePlay() {
        val v = view ?: return
        v.api.playPause()
    }

    /** Stops alphaTab's player (the screen is leaving, or another page shows). */
    fun stop() {
        try { view?.api?.pause() } catch (_: Throwable) {}
    }
}
