package com.mixdeck

import android.app.Activity
import android.app.AlertDialog
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import com.mixdeck.engine.Deck
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Recordings
import com.mixdeck.ui.Console
import com.mixdeck.ui.MenuItem
import com.mixdeck.ui.Menus
import kotlin.concurrent.thread

/** The app's audio engine lives here for as long as MixDeck is open, whatever Android does with its screens. */
object Engine {
    var mixer: Mixer? = null
    var audio: AudioOut? = null
    var recorder: Recorder? = null
    /** The console with Auto DJ, the songs on their way to the decks, REC's saves: what the screens show and steer. */
    var session: Session? = null
    /** REC's text while a mix is being saved ("SAVING", "42%"), else null. */
    @Volatile var saving: String? = null
    /** Recordings an earlier run left unsaved were looked for (once per run, before anything records). */
    var leftoversChecked = false
    /**
     * When a mix couldn't be saved this run (elapsedRealtime), else 0: unsaved recordings are looked
     * for again when MixDeck is back in front, a minute or more later.
     */
    @Volatile var saveFailedAt = 0L
    /** A recording or save problem that happened while MixDeck wasn't in front: shown when it is again. */
    @Volatile var missed: String? = null
    val deckTrackIds = arrayOfNulls<String>(2)
    /** Gets suggestions ready while a song plays (on Wi-Fi), and learns the user's taste from what the decks play. */
    var ahead: ReadyAhead? = null
    var follower: SetFollower? = null

    private fun get(app: Context): Mixer = mixer ?: Mixer(AudioOut.deviceSampleRate(app)).also { m ->
        mixer = m
        // Key lock's first use mustn't make the sound stutter.
        thread(isDaemon = true, name = "warm up") { Deck.warmUp() }
        audio = AudioOut(app, m).apply { start() }
    }

    /** What goes on now, or a new start. */
    fun session(ctx: Context): Session = session ?: run {
        val app = ctx.applicationContext
        val m = get(app)
        Session(app, m, recorder ?: Recorder(app, m).also { recorder = it }).also { session = it }
    }
}

/**
 * MixDeck's screen: shows the [Session]'s console, and opens the library, the menus and the questions.
 * Android may make it again or drop it at any time, so nothing that has to go on is kept here.
 */
class MainActivity : Activity() {
    private lateinit var session: Session
    private val mixer get() = session.mixer
    private val console get() = session.console
    private lateinit var updater: Updater
    private lateinit var midi: com.mixdeck.midi.MidiRouter
    private lateinit var midiIn: PhoneMidi
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var destroyed = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        session = Engine.session(this)
        // A mix still saving counts as recording: installing would close MixDeck in the middle of the save.
        updater = Updater(this, busy = { mixer.decks.any { it.playing } || session.recordingOrSaving },
            recording = { session.recordingOrSaving },
            // No automatic update popups over the tutorial or a newcomer's Start card: the ☰ badge only.
            quiet = { console.tutorial != null || (console.newcomer && console.showStart()) },
            // "Downloaded · install it from ☰" goes on the console's notice line, over the music.
            notify = { console.say(it, ms = 6000) },
            readyWhen = { UpdatePolicy.readyWhen(mixer.decks.any { it.playing }, session.recorder.recording, session.saving != null) })
        session.screen = this
        updater.resumeDownloaded()
        setContentView(DjView(this, console))
        hideSystemBars()
        // (Made again, it had the pick that came with this intent already.)
        if (savedInstanceState == null) handleLoadIntent(intent)
        updater.welcomeBack()
        // A plugged-in DJ controller drives the console (☰ → MIDI controller… links its controls).
        midi = com.mixdeck.midi.MidiRouter(mixer, console,
            openLibrary = { d -> main.post { if (!destroyed && session.arriving(d) == null) openLibrary(d) } },
            next = { main.post { if (!destroyed) suggestNext(console.nextPlan()) } },
            record = { main.post { if (!destroyed) session.toggleRecord() } },
        ).also { r ->
            r.map = com.mixdeck.midi.MidiMap.decode(session.prefs.getString("midiMap", ""))
            r.saveMap = { session.prefs.edit().putString("midiMap", r.map.encode()).apply() }
            r.onFirstNote = { console.say(Menus.playingFromKeyboard(mixer.bass.sound.label), ms = 6000) }
            r.soundChanged = { console.say(Menus.soundNow(mixer.bass.sound.label)); main.post { session.saveSettings() } }
        }
        midiIn = PhoneMidi(this, midi) { name -> console.say(midi.connected(name), ms = 8000) }
        midiIn.start()
    }

    /** In front (between onResume and onPause): notices can be seen. */
    var resumed = false
        private set

    override fun onPause() {
        super.onPause()
        resumed = false
        // Still in front: the last moment it may start, before you switch to another app.
        session.keepPlaying()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        session.backInFront()
        // Checks for updates at launch, then again when 6 hours have passed while MixDeck stays open.
        updater.onResume()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        updater.onPermissionResult(requestCode)
    }

    /** The ☰ badge: an update was found, is downloading, or is downloaded and ready to install. */
    fun updateReady() = updater.hasNews

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleLoadIntent(intent)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemBars()
    }

    override fun onDestroy() {
        super.onDestroy()
        destroyed = true
        if (::midiIn.isInitialized) midiIn.stop()
        console.cancelPointers()
        // MixDeck was closed, unless it has been opened again already: then a new screen shows the same session.
        if (session.screen === this) { session.screen = null; if (isFinishing) session.close() }
    }

    private fun hideSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            window.insetsController?.let {
                it.hide(WindowInsets.Type.systemBars())
                it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or View.SYSTEM_UI_FLAG_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_LAYOUT_STABLE)
        }
    }

    // ---------------------------------------------------------------- loading tracks

    /** LOAD: straight to the library. Picking asks first if the deck is playing (PickCheck). */
    fun openLibrary(deck: Int) {
        startActivityForResult(Intent(this, LibraryActivity::class.java).putExtra(LibraryActivity.EXTRA_DECK, deck), REQ_LIBRARY)
    }

    fun suggestNext(next: Console.NextPlan) {
        val after = next.after
        if (after == null) {
            AlertDialog.Builder(this).setTitle("What to play next")
                .setMessage("Load a song on a deck first. Then NEXT suggests songs that fit after it: a key that blends, " +
                    "a tempo close enough to sync, and the energy you want.")
                .setPositiveButton("Pick a song") { _, _ -> openLibrary(0) }
                .setNegativeButton("OK", null).show()
            return
        }
        // No "deck is playing" question here: browsing is harmless; LibraryActivity asks when you pick.
        startActivityForResult(Intent(this, LibraryActivity::class.java)
            .putExtra(LibraryActivity.EXTRA_DECK, next.target).putExtra(LibraryActivity.EXTRA_AFTER, after)
            .putExtra(LibraryActivity.EXTRA_WAITING, next.waiting).putExtra(LibraryActivity.EXTRA_SUGGEST, true), REQ_LIBRARY)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_LIBRARY && resultCode == RESULT_OK && data != null) handleLoadIntent(data)
        if (requestCode == REQ_HELP && resultCode == HelpActivity.RESULT_SHOW_KEY) console.helpMode = true
        if (requestCode == REQ_HELP && resultCode == HelpActivity.RESULT_TUTORIAL) startTutorial()
    }

    /** A pick from the library (or the share menu): the song, its deck, SYNC, and when to load it. */
    private fun handleLoadIntent(i: Intent?) {
        if (i == null) return
        val pick = SongPick.fromExtras { i.getStringExtra(it) } ?: return
        SongPick.KEYS.forEach(i::removeExtra)
        val deck = i.getIntExtra(LibraryActivity.EXTRA_DECK, 0).coerceIn(0, 1)
        val whenToLoad = runCatching { Placement.When.valueOf(i.getStringExtra(LibraryActivity.EXTRA_WHEN) ?: "") }.getOrDefault(Placement.When.NOW)
        session.songs.pick(pick, Placement(deck, i.getBooleanExtra(LibraryActivity.EXTRA_SYNC, false), whenToLoad))
    }

    // ---------------------------------------------------------------- menus

    fun deckMenu(deck: Int) {
        val d = mixer.decks[deck]
        val songs = session.songs
        // During the tutorial an empty deck's strip does nothing (its song is on the way).
        if (console.tutorial != null && !d.loaded) return
        val items = ArrayList<Pair<String, () -> Unit>>()
        // The song waiting for this deck, or downloading for it, comes first.
        songs.waiting(deck)?.let { title -> items += "Cancel up next: $title" to { songs.cancelNext(deck) } }
        songs.downloading(deck)?.let { title ->
            items += "Stop downloading \"$title\"" to { songs.stopDownload(deck) }
            items += "Pick another song" to { openLibrary(deck) }
        }
        if (!d.loaded) {
            if (items.isEmpty()) openLibrary(deck)
            else AlertDialog.Builder(this).setTitle("Deck ${deckName(deck)}")
                .setItems(items.map { it.first }.toTypedArray()) { _, which -> items[which].second() }.show()
            return
        }
        val fx = d.fx
        items += "Double the BPM (${"%.1f".format(d.bpm * 2)})" to { session.fixBeats(deck) { on, a -> if (a.bpm > 0) on.setAnalysis(a.withBpm(a.bpm * 2)) } }
        items += "Halve the BPM (${"%.1f".format(d.bpm / 2)})" to { session.fixBeats(deck) { on, a -> if (a.bpm > 0) on.setAnalysis(a.withBpm(a.bpm / 2)) } }
        items += "Put the first beat here" to { session.fixBeats(deck) { on, a -> on.setAnalysis(a.withBpm(if (a.bpm > 0) a.bpm else 120.0, on.positionSec)) } }
        items += "Echo/flanger timing: ${beatsLabel(fx.beats)} beat" to {
            synchronized(mixer.lock) { fx.beats = when (fx.beats) { 0.5 -> 0.75; 0.75 -> 1.0; 1.0 -> 0.25; else -> 0.5 } }
        }
        items += "Reset pitch to 0%" to { synchronized(mixer.lock) { d.pitch = 0.0 } }
        items += "Eject" to { synchronized(mixer.lock) { d.eject(); Engine.deckTrackIds[deck] = null } }
        AlertDialog.Builder(this).setTitle("Deck ${deckName(deck)}: ${d.title}")
            .setItems(items.map { it.first }.toTypedArray()) { _, which -> items[which].second() }.show()
    }

    private fun beatsLabel(b: Double) = when (b) { 0.25 -> "¼"; 0.5 -> "½"; 0.75 -> "¾"; else -> "1" }

    /** Pick from a list (a pad's sound, the bass sound): tap one. */
    fun choose(title: String, items: List<Pair<String, String>>, current: Int, pick: (Int) -> Unit) {
        main.post {
            if (destroyed) return@post
            val labels = items.map { (name, about) -> "$name · $about" }.toTypedArray()
            AlertDialog.Builder(this).setTitle(title)
                .setSingleChoiceItems(labels, current) { d, which -> d.dismiss(); pick(which) }
                .setNegativeButton("Cancel", null).show()
        }
    }

    /** ☰: the same short menu as the computer's (Menus.mainMenu); it fits in landscape. */
    fun mainMenu() {
        val items = Menus.mainMenu(updater.menuLabel(), BuildConfig.VERSION_NAME, computer = false)
        AlertDialog.Builder(this).setTitle(Menus.title(BuildConfig.VERSION_NAME))
            .setItems(items.map { it.second }.toTypedArray()) { _, which ->
                when (items[which].first) {
                    MenuItem.UPDATE -> updater.menuPick()
                    MenuItem.LEARN -> startTutorial()
                    MenuItem.HELP -> openGuide()
                    MenuItem.MIXES -> startActivity(Intent(this, MixesActivity::class.java))
                    MenuItem.SETTINGS -> SettingsPanel.show(this, mixer, saved = session::saveSettings, checkUpdates = { updater.check(manual = true) },
                        getReady = session.prefs.getBoolean("getReady", true)) { on -> session.prefs.edit().putBoolean("getReady", on).apply() }
                    MenuItem.MIDI -> MidiSetup.show(this, midi, midiIn) { session.prefs.edit().putString("midiMap", midi.map.encode()).apply() }
                    MenuItem.CHECK -> updater.check(manual = true)
                }
            }.show()
    }

    /** Help & guide (☰, or the labels banner). */
    fun openGuide() = startActivityForResult(Intent(this, HelpActivity::class.java), REQ_HELP)

    /** 🎧 went on while split cue is off: pre-listening needs it, so offer to turn it on. */
    fun splitCueOff() {
        if (session.splitCueAsked || isFinishing) return
        session.splitCueAsked = true
        AlertDialog.Builder(this).setTitle(Menus.SplitCue.TITLE).setMessage(Menus.SplitCue.MESSAGE)
            .setPositiveButton(Menus.SplitCue.TURN_ON) { _, _ -> synchronized(mixer.lock) { mixer.splitCue = true }; session.saveSettings() }
            .setNegativeButton(Menus.SplitCue.NOT_NOW, null).show()
    }

    // ---------------------------------------------------------------- tutorial

    fun startTutorial() {
        val ask = Menus.tutorialStart(mixer.decks.any { it.playing }, session.recorder.recording,
            picksWaiting = session.songs.picksWaiting) ?: return session.beginTutorial()
        AlertDialog.Builder(this).setTitle("Start the tutorial?").setMessage(ask)
            .setPositiveButton("Start") { _, _ -> session.beginTutorial() }
            .setNegativeButton("Cancel", null).show()
    }

    private fun deckName(i: Int) = if (i == 0) "A" else "B"

    companion object {
        const val REQ_LIBRARY = 1
        const val REQ_HELP = 3
    }
}
