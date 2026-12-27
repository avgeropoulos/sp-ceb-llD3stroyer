package com.mixdeck

import com.mixdeck.engine.Analyzer
import com.mixdeck.engine.FeatureExtractor
import com.mixdeck.engine.OldBeats
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.TrackAnalysis
import com.mixdeck.engine.TrackFeatures
import com.mixdeck.engine.needMemory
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
        val saved = store.loadAnalysis(track)
        var analysis = saved
        // Nothing that goes wrong here keeps a song off the deck: not a full phone, which can't save what
        // was found, nor a mix so long that there isn't the memory to listen to all of it.
        fun keep(changed: Track, write: () -> Unit) { track = changed; runCatching(write).onFailure { it.printStackTrace() } }
        fun features(f: TrackFeatures) = keep(track.with(f)) { store.save(track) }
        try {
            if (!track.hasGrid || !track.hasFeatures) needMemory(pcm.frames * 3L / 2) // (what listening takes)
            if (saved == null || !track.hasGrid) {
                val before = track.bpm
                val (a, f, byHand) = listen(track, saved, pcm, progress)
                val now = store.get(t.id)
                // Put right by hand in the meantime, maybe for the second time.
                if (now != null && now.gridFixed && (!track.gridFixed || now.bpm != track.bpm || now.firstBeatSec != track.firstBeatSec)) return analyze(now, pcm, progress)
                analysis = a
                keep(track.with(a, Analyzer.loudnessDb(pcm), pcm.frames / pcm.sampleRate.toDouble(), byHand)) { store.saveAnalysis(track, a) }
                if (f != null) features(f)
                // Energy is measured against the beat: another tempo means measuring it again.
                else if (abs(a.bpm - before) > 0.5) track = track.copy(featuresVersion = 0)
            }
            if (!track.hasFeatures) features(FeatureExtractor.extract(pcm, track.bpm) { p -> progress(0.6f + p * 0.4f) })
        } catch (e: OutOfMemoryError) {
            e.printStackTrace()
            // How loud it is takes hardly any memory, and the deck has to know.
            if (!track.hasGrid) track = track.copy(loudnessDb = Analyzer.loudnessDb(pcm))
        }
        progress(1f)
        val a = analysis ?: Analyzer.waveformOnly(pcm)
        return track to a.withKey(track.key, track.keyConfidence, track.tuningCents)
    }

    /**
     * Beats, parts and (when it hasn't got today's yet) key and energy of a song, and whether its tempo
     * or beat 1 is the user's own: those stay, and the rest is found around them.
     */
    private fun listen(track: Track, saved: TrackAnalysis?, pcm: Pcm, progress: (Float) -> Unit): Triple<TrackAnalysis, TrackFeatures?, Boolean> {
        fun all(fixed: TrackAnalysis?): Pair<TrackAnalysis, TrackFeatures?> =
            if (track.hasFeatures) Analyzer.analyze(pcm, fixed) { p -> progress(p * 0.6f) } to null else Analyzer.listen(pcm, fixed, progress)
        fun kept(own: TrackAnalysis) = all(own).let { Triple(it.first, it.second, true) }
        if (saved == null || saved.bpm <= 0) return all(null).let { Triple(it.first, it.second, false) }
        if (track.gridFixed) return kept(saved)
        // Older versions didn't note what was put right by hand.
        val byHand = if (track.gridVersion == 0) OldBeats.byHand(pcm, saved) else OldBeats.ByHand.NOTHING
        if (byHand == OldBeats.ByHand.FIRST_BEAT) return kept(saved)
        val (a, f) = all(null)
        if (byHand == OldBeats.ByHand.NOTHING || a.bpm > 0 && abs(saved.bpm / a.bpm - 1) < 0.03) return Triple(a, f, false)
        // Only the tempo was: today's beats, counted twice or half as fast if that makes it the user's.
        val r = if (a.bpm > 0) saved.bpm / a.bpm else 0.0
        return kept(if (abs(r / 2 - 1) < 0.03) a.withBpm(a.bpm * 2) else if (abs(r * 2 - 1) < 0.03) a.withBpm(a.bpm / 2) else saved)
    }

    /** Decodes and analyses a song if it hasn't got today's beats, key and energy yet. (A mix that's too long for that stays as it was.) */
    fun ensureFeatures(t: Track, progress: (Float) -> Unit = {}): Track {
        if (t.hasFeatures && t.hasGrid) return t
        val pcm = decode(store.audioFile(t.id)) { p -> progress(p * 0.5f) }
        return analyze(t, pcm) { p -> progress(0.5f + p * 0.5f) }.first.let { if (it.hasGrid) it else t }
    }
}
