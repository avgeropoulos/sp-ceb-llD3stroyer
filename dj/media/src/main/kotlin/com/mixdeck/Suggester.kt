package com.mixdeck

import com.mixdeck.engine.Analyzer
import com.mixdeck.engine.FeatureExtractor
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.TrackAnalysis
import java.io.File
import kotlin.math.abs

/**
 * Makes sure songs on the device have a beat grid, key, energy and timbre, for "what should I
 * play next?" ([NextSongs]) and when a song is loaded onto a deck.
 *
 * Everything here is slow (decoding, analysis): call it from a background thread.
 * [decode] is the platform's decoder (MediaCodec on the phone, FFmpeg on the computer).
 */
class Suggester(
    private val store: TrackStore,
    private val decode: (File, (Float) -> Unit) -> Pcm,
) {
    /**
     * Fills in everything a decoded song is missing (beat grid, waveform, key, energy, timbre) and
     * saves it. Also used when a song is loaded onto a deck, since it's decoded then anyway.
     */
    fun analyze(t: Track, pcm: Pcm, progress: (Float) -> Unit = {}): Pair<Track, TrackAnalysis> {
        var track = store.get(t.id) ?: t
        var analysis = store.loadAnalysis(track)
        if (analysis == null || !track.hasGrid) {
            // The user's own tempo and beat 1 stay; the rest is found around them.
            val fixed = analysis?.takeIf { track.gridFixed && it.bpm > 0 }
            val before = track.bpm
            val both = if (track.hasFeatures) null else Analyzer.listen(pcm, fixed, progress)
            analysis = both?.first ?: Analyzer.analyze(pcm, fixed) { p -> progress(p * 0.6f) }
            track = store.saveAnalysis(track, analysis, Analyzer.loudnessDb(pcm), pcm.frames / pcm.sampleRate.toDouble())
            if (both != null) track = both.second.let { f -> store.saveFeatures(track, f.key, f.keyConfidence, f.tuningCents, f.energy, f.timbre) }
            // Energy is measured against the beat: another tempo means measuring it again.
            else if (abs(track.bpm - before) > 0.5 && track.featuresVersion > 0) track = track.copy(featuresVersion = 0).also(store::save)
        }
        if (!track.hasFeatures) {
            val f = FeatureExtractor.extract(pcm, track.bpm) { p -> progress(0.6f + p * 0.4f) }
            track = store.saveFeatures(track, f.key, f.keyConfidence, f.tuningCents, f.energy, f.timbre)
        }
        progress(1f)
        return track to (store.loadAnalysis(track) ?: analysis)
    }

    /** Decodes and analyses a song if it hasn't got today's beats, key and energy yet. */
    fun ensureFeatures(t: Track, progress: (Float) -> Unit = {}): Track {
        if (t.hasFeatures && t.hasGrid) return t
        val pcm = decode(store.audioFile(t.id)) { p -> progress(p * 0.5f) }
        return analyze(t, pcm) { p -> progress(0.5f + p * 0.5f) }.first
    }
}
