package com.mixdeck

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import com.mixdeck.engine.AutoMix
import com.mixdeck.engine.BassSound
import com.mixdeck.engine.Deck
import com.mixdeck.engine.Direction
import com.mixdeck.engine.FxType
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Recordings
import com.mixdeck.engine.Sampler
import com.mixdeck.engine.TrackAnalysis
import com.mixdeck.engine.WavWriter
import com.mixdeck.engine.XfadeCurve
import com.mixdeck.ui.Console
import com.mixdeck.ui.Menus
import com.mixdeck.ui.TextMetrics
import com.mixdeck.ui.Tutorial
import com.mixdeck.ui.Tutorials
import java.io.File
import java.util.concurrent.CancellationException
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/**
 * What goes on behind the screen for as long as MixDeck is open: the console with Auto DJ, the songs
 * on their way to the decks, REC and saving mixes, the tutorial's songs, the settings.
 *
 * It isn't in the activity because Android may drop that while another app is in front, or make it
 * again (a wallpaper with new colours is enough). The music never noticed, and nothing here does
 * either. The [screen] shows the console, and opens what has to be chosen or asked.
 */
class Session(private val app: Context, val mixer: Mixer, val recorder: Recorder) : Console.Host {
    /** The screen, while there is one. */
    var screen: MainActivity? = null
    @Volatile private var closed = false

    private val main = Handler(Looper.getMainLooper())
    val prefs = app.getSharedPreferences("mixdeck", Context.MODE_PRIVATE)!!
    private val store = TrackStore(app.filesDir)
    private val suggester = Suggester(store) { f, p -> Decoder.decode(f, progress = p) }
    /** Small jobs with files, off the screen's thread. */
    private val files = ThreadPoolExecutor(1, 1, 30, TimeUnit.SECONDS, LinkedBlockingQueue()).apply { allowCoreThreadTimeOut(true) }

    val console = Console(mixer, this, computer = false)

    /** Gets picked songs onto the decks, downloading them while you carry on mixing. */
    val songs: DeckLoader = DeckLoader(mixer, store, suggester, object : DeckLoader.Host {
        override fun later(ms: Long, f: () -> Unit) { main.postDelayed({ if (!closed) f() }, ms) }
        override fun say(text: String, deck: Int, error: Boolean) = console.say(text, deck, error)
        override fun started() = autoSongs.loading()
        override fun put(deck: Int, id: String) { Engine.deckTrackIds[deck] = id }
        override fun autoPlays() = console.autoDj.atWork
        override fun loaded() = markLoaded()
        // The tutorial hides notices: its first step offers Try again instead.
        override fun failed(e: Throwable) { console.tutorial?.takeIf { it.index == 0 }?.let { it.failed = true; it.status = Menus.tutorialSongsFailed(Problems.explain(e)) } }
    }, computer = false) { f, p -> Decoder.decode(f, progress = p) }

    /** Finds the songs Auto DJ plays, in the Suggested tab's direction. */
    override val autoSongs: AutoPicker = AutoPicker(store, suggester, Suggesting.quickLook(app), mixer, { Engine.deckTrackIds[it] }, { Engine.ahead },
        direction = { Direction.entries[prefs.getInt("nextDirection", 0).coerceIn(0, 2)] },
        net = { Suggesting.net(app) },
        say = { text, deck -> console.say(text, deck, ms = 6000) },
        load = { pick, to -> songs.offer(pick, to) { console.autoDj.on } })

    /** The tutorial's songs on their way: "Downloading Air Force Ones… 37%", "Up next: Grillz". */
    private val tutLoading = arrayOfNulls<String>(2)

    /** When Auto DJ was last off, or some music played (elapsedRealtime). */
    private var autoIdleSince = SystemClock.elapsedRealtime()

    /** Every 2 seconds: keeps [KeepPlayingService] on while [busy], notes what the decks play, and says when there's no sound output. */
    private val everyTwoSeconds = object : Runnable {
        override fun run() {
            if (closed) return
            if (!console.autoDj.on || mixer.decks.any { it.playing }) autoIdleSince = SystemClock.elapsedRealtime()
            keepPlaying()
            if (Engine.audio?.silent == true) console.say(Menus.NO_SOUND, error = true)
            if (console.tutorial == null) Engine.follower?.tick(mixer, console.autoDj.on) { Engine.deckTrackIds[it] }
            main.postDelayed(this, 2000)
        }
    }

    init {
        TextMetrics.current = AndroidTextMetrics
        restoreSettings()
        Engine.ahead = ReadyAhead(store, suggester, Suggesting.quickLook(app), mixer, { Engine.deckTrackIds[it] }) {
            prefs.getBoolean("getReady", true) && Suggesting.mayPrepare(app)
        }
        Engine.follower = SetFollower(store)
        recorder.onFailed = { main.post { recordingFailed() } }
        // Never loaded a song: the Start card welcomes a newcomer (songs saved by an older version count).
        console.newcomer = !prefs.getBoolean("everLoaded", false)
        if (console.newcomer) files.execute { if (store.all().isNotEmpty()) main.post { markLoaded() } }
        if (!Engine.leftoversChecked) { Engine.leftoversChecked = true; recoverMixes() }
        main.post(everyTwoSeconds)
    }

    /** MixDeck was closed: everything stops, and a mix that was being recorded is saved. */
    fun close() {
        if (closed) return
        closed = true
        console.autoDj.stop()
        main.removeCallbacks(everyTwoSeconds)
        songs.close()
        val wav = recorder.stop()
        Engine.recorder = null
        Engine.audio?.stop(); Engine.audio = null
        Engine.ahead?.close(); Engine.ahead = null; Engine.follower = null
        // (No song still loading can put its id back afterwards: [songs] was closed.)
        synchronized(mixer.lock) { Engine.mixer = null; Engine.deckTrackIds.fill(null) }
        Engine.session = null
        // If this save fails or is cut off, the recording stays and is saved next time MixDeck opens.
        wav?.let { runCatching { MixStore(app).save(it, "Unsaved mix ${stamp()}") {} } }
        KeepPlayingService.keep(app, false)
    }

    // ---------------------------------------------------------------- while another app is in front

    /** Music, REC, a save or a download is going on: MixDeck keeps running while you're in another app. */
    private fun busy() = mixer.decks.any { it.playing } || autoSoon() || recordingOrSaving || songs.busy || tutLoading.any { it != null }

    /** Auto DJ is on and music will go on soon. When nothing has played for a while, it no longer keeps the phone awake. */
    private fun autoSoon() = console.autoDj.on && SystemClock.elapsedRealtime() - autoIdleSince < AUTO_IDLE_MS

    fun keepPlaying() = KeepPlayingService.keep(app, busy())

    // ---------------------------------------------------------------- what the console asks

    override fun loadingText(deck: Int) = arriving(deck) ?: autoSongs.finding(deck)
    override fun upNext(deck: Int): String? = songs.upNext(deck)

    /** A song is downloading or loading for [deck]: how far it is, or null. */
    fun arriving(deck: Int): String? = songs.loading(deck) ?: tutLoading[deck]

    override fun deckStarted(deck: Int) {
        val id = Engine.deckTrackIds[deck] ?: return
        files.execute { store.markPlayed(id) }
        if (console.tutorial == null) Engine.ahead?.songStarted(deck)
    }

    // What the screen opens or knows.
    override fun openLibrary(deck: Int) { screen?.openLibrary(deck) }
    override fun suggestNext(next: Console.NextPlan) { screen?.suggestNext(next) }
    override fun deckMenu(deck: Int) { screen?.deckMenu(deck) }
    override fun mainMenu() { screen?.mainMenu() }
    override fun openGuide() { screen?.openGuide() }
    override fun startTutorial() { screen?.startTutorial() }
    override fun splitCueOff() { screen?.splitCueOff() }
    override fun updateReady() = screen?.updateReady() ?: false
    override fun choose(title: String, items: List<Pair<String, String>>, current: Int, pick: (Int) -> Unit) { screen?.choose(title, items, current, pick) }

    /** A song loaded: from now on the Start card greets a returning user. */
    private fun markLoaded() {
        console.newcomer = false
        if (!prefs.getBoolean("everLoaded", false)) prefs.edit().putBoolean("everLoaded", true).apply()
    }

    /** The DJ puts the tempo or beat 1 of deck [deck]'s song right: it's remembered with the song. */
    fun fixBeats(deck: Int, change: (Deck, TrackAnalysis) -> Unit) {
        val d = mixer.decks[deck]
        synchronized(mixer.lock) { d.analysis?.let { change(d, it) } }
        val id = Engine.deckTrackIds[deck]; val a = d.analysis
        if (id != null && a != null) runCatching { store.updateGrid(id, a) }
            .onFailure { console.say("Changed for now, but it couldn't be saved: ${it.message}", deck, error = true) }
    }

    /** 🎧's question about split cue was asked: not again until MixDeck is opened again. */
    var splitCueAsked = false

    // ---------------------------------------------------------------- settings

    override fun settingsChanged() = saveSettings()

    fun saveSettings() {
        prefs.edit().putFloat("master", mixer.master).putFloat("sampler", mixer.sampler.volume)
            .putFloat("bassVol", mixer.bass.volume).putString("bassSound", mixer.bass.sound.name).putString("pads", mixer.sampler.encode())
            .putBoolean("scratchCurve", mixer.curve == XfadeCurve.SCRATCH).putBoolean("quantize", mixer.quantize)
            .putBoolean("keyLockA", mixer.decks[0].keyLock).putBoolean("keyLockB", mixer.decks[1].keyLock)
            .putBoolean("splitCue", mixer.splitCue).putBoolean("quickKeys", mixer.quickKeys).putInt("mixBars", mixer.autoMix.bars)
            .putString("mixStyle", mixer.autoMix.style.name).apply()
    }

    private fun restoreSettings() = synchronized(mixer.lock) {
        mixer.master = prefs.getFloat("master", 0.85f)
        mixer.sampler.volume = prefs.getFloat("sampler", 0.7f)
        mixer.bass.volume = prefs.getFloat("bassVol", 0.85f)
        mixer.bass.sound = BassSound.values().firstOrNull { it.name == prefs.getString("bassSound", "") } ?: BassSound.FINGER
        mixer.sampler.assignAll(Sampler.decode(prefs.getString("pads", null)))
        mixer.curve = if (prefs.getBoolean("scratchCurve", false)) XfadeCurve.SCRATCH else XfadeCurve.SMOOTH
        mixer.quantize = prefs.getBoolean("quantize", true)
        mixer.decks[0].keyLock = prefs.getBoolean("keyLockA", Mixer.KEY_LOCK); mixer.decks[1].keyLock = prefs.getBoolean("keyLockB", Mixer.KEY_LOCK)
        mixer.splitCue = prefs.getBoolean("splitCue", false)
        mixer.quickKeys = prefs.getBoolean("quickKeys", true)
        mixer.autoMix.bars = prefs.getInt("mixBars", 8)
        mixer.autoMix.style = AutoMix.Style.of(prefs.getString("mixStyle", null))
    }

    // ---------------------------------------------------------------- tutorial

    /** Starts the tutorial (the screen has asked first, when something was going on). */
    fun beginTutorial() {
        // A running recording is saved first, so the tutorial isn't recorded into the mix.
        if (recorder.recording) stopRecord()
        // No song picked earlier may land in the middle of the tutorial.
        songs.clear()
        // A clean console: stopped decks, flat EQs, crossfader centred, effects off, vinyl on.
        synchronized(mixer.lock) {
            for (d in mixer.decks) {
                d.pause(); d.eqLow = 0f; d.eqMid = 0f; d.eqHigh = 0f; d.filter = 0f; d.trimDb = 0.0
                d.volume = 1f; d.pitch = 0.0; d.fx.on = false; d.fx.type = FxType.ECHO
                d.fx.amount = 0.5f; d.vinylMode = true; d.headphone = false
                if (d.loopOn) d.loopToggle()
                for (h in 0..3) d.clearHotCue(h)
                // Empty decks: step 1 waits for Nelly's songs, not whatever was on the decks.
                d.eject()
            }
            Engine.deckTrackIds.fill(null)
            mixer.crossfader = 0f
        }
        val t = Tutorials.nelly()
        console.tutorial = t
        fetchTutorialSongs(t, onlyMissing = false)
    }

    /** Step 1 couldn't get the songs and "Try again" was tapped: fetch the ones still missing. */
    override fun retryTutorialSongs() {
        val t = console.tutorial ?: return
        t.failed = false
        t.status = null
        fetchTutorialSongs(t, onlyMissing = true)
    }

    /**
     * Gets the tutorial's songs (with [onlyMissing], for "Try again", only those whose deck is still
     * empty), downloading them the first time, and loads them. The progress shows on the decks
     * ("Downloading Air Force Ones… 37%", "Up next: Grillz") and on the card ("Song 1 of 2 · …").
     * Stops when the tutorial is closed.
     */
    private fun fetchTutorialSongs(t: Tutorial, onlyMissing: Boolean) {
        val todo = listOf(0 to Tutorials.NELLY_A, 1 to Tutorials.NELLY_B)
            .filter { (deck, _) -> !onlyMissing || (!mixer.decks[deck].loaded && songs.loading(deck) == null) }
        if (todo.isEmpty()) return
        todo.forEachIndexed { n, (deck, song) -> tutLoading[deck] = if (n == 0) "Getting ${song.title}…" else "Up next: ${song.title}" }
        Thread({
            var current = -1
            try {
                for ((deck, song) in todo) {
                    current = deck
                    fun show(msg: String) {
                        if (console.tutorial !== t || closed) throw CancellationException("The tutorial was closed")
                        tutLoading[deck] = msg
                        t.status = "Song ${deck + 1} of 2 · $msg"
                    }
                    show("Getting ${song.title}…")
                    val id = SongFetcher.findOrDownload(store, song, ::show)
                    show("Loading onto deck ${Console.deckName(deck)}…")
                    main.post {
                        if (console.tutorial === t && !closed) songs.load(id, Placement(deck, sync = false, Placement.When.REPLACE))
                        tutLoading[deck] = null
                    }
                }
                t.status = null
            } catch (e: Throwable) {
                for ((deck, _) in todo) if (deck >= current) tutLoading[deck] = null
                if (e is CancellationException || console.tutorial !== t) return@Thread
                t.status = Menus.tutorialSongsFailed(Problems.explain(e))
                t.failed = true
            }
        }, "tutorial songs").start()
    }

    // ---------------------------------------------------------------- recording

    /** REC's text while a mix is being saved ("SAVING", "42%"), else null. */
    val saving: String? get() = Engine.saving

    /** A mix is being recorded or saved: nothing may close MixDeck in the middle of it. */
    val recordingOrSaving get() = recorder.recording || saving != null

    override fun savingText() = saving
    override fun recording() = recorder.recording
    override fun recordSeconds() = recorder.seconds

    /** REC: starts recording, or stops and saves it. */
    override fun toggleRecord() {
        saving?.let { console.say(Menus.recWaitsForSave(it)); return }
        if (recorder.recording) return stopRecord()
        runCatching { recorder.start() }.onFailure { console.say("Couldn't start recording: ${it.message}", error = true) }
    }

    /**
     * REC held while recording: stops and saves the mix straight away as "Mix 14 Nov 2026 21.30"
     * (rename it in My mixes). No dialogs, so the music carries on. Too short to be a mix: thrown away.
     */
    override fun stopRecord() {
        if (saving != null) return
        val wav = recorder.stop() ?: return
        val secs = (wav.length() - 44) / 4.0 / mixer.sampleRate
        if (secs < Menus.MIN_RECORDING_SECONDS) { wav.delete(); console.say(Menus.tooShort(secs)); return }
        saveMixes(listOf(wav to "Mix ${stamp()}"))
    }

    /** The recording couldn't be written any more (storage full): it stopped, so save what was recorded. */
    private fun recordingFailed() {
        if (closed || !recorder.recording) return
        tellProblem(Menus.recordingStopped(recorder.seconds))
        stopRecord()
    }

    /** The screen is in front again: what went wrong while it wasn't is told now. */
    fun backInFront() {
        Engine.missed?.let { console.say(it, error = true, ms = 15000); Engine.missed = null }
        // A save failed earlier (storage full?): with nothing recording or saving, every recording left is unsaved.
        val failed = Engine.saveFailedAt
        if (failed != 0L && SystemClock.elapsedRealtime() - failed > 60_000 && !recordingOrSaving) {
            Engine.saveFailedAt = 0L
            recoverMixes()
        }
    }

    /**
     * Recordings an earlier run never saved (MixDeck was swiped away, killed or crashed while
     * recording, or the save failed): saved now as "Recovered mix <when it started>". Older
     * versions recorded into the cache. Runs at the start of a run, before anything records, and
     * after a failed save when MixDeck is back in front with nothing recording or saving.
     */
    private fun recoverMixes() {
        val left = Recordings.leftovers(listOf(Recorder.dir(app), app.cacheDir), idleMs = 0)
        if (left.isNotEmpty()) saveMixes(left.map { it to "Recovered mix ${stamp(Recordings.startedAt(it) ?: it.lastModified())}" }, recovered = true)
    }

    /**
     * Saves recorded WAVs as mixes, one after the other, in the background (REC shows SAVING), and
     * says how each went. A WAV that can't be saved stays, and is tried again when MixDeck is back in front.
     */
    private fun saveMixes(mixes: List<Pair<File, String>>, recovered: Boolean = false) {
        Engine.saving = "SAVING"
        Thread({
            for ((wav, name) in mixes) {
                // A recording cut off before it was closed gets a proper header first.
                val secs = runCatching { WavWriter.repair(wav) }.getOrDefault(0.0)
                if (secs < Menus.MIN_RECORDING_SECONDS) { wav.delete(); continue }
                val r = runCatching { MixStore(app).save(wav, name) { p -> Engine.saving = "${(p * 100).toInt()}%" } }
                if (r.isFailure) Engine.saveFailedAt = SystemClock.elapsedRealtime()
                main.post {
                    r.onSuccess { m -> console.say(if (recovered) Menus.recoveredMix(m.name, secs) else Menus.savedMix(m.name, secs), ms = 6000) }
                        .onFailure { tellProblem(Menus.saveFailed(it.message)) }
                }
            }
            Engine.saving = null
        }, "save mix").start()
    }

    /** A recording or save problem: on the notice line, and again when MixDeck is back in front if it isn't now. */
    private fun tellProblem(text: String) {
        if (screen?.resumed != true) Engine.missed = text
        console.say(text, error = true)
    }

    private fun stamp(ms: Long = System.currentTimeMillis()) =
        java.text.SimpleDateFormat("d MMM yyyy HH.mm", java.util.Locale.getDefault()).format(java.util.Date(ms))

    private companion object {
        /** With no music for this long, Auto DJ doesn't keep MixDeck running in the background. */
        const val AUTO_IDLE_MS = 5 * 60_000L
    }
}
