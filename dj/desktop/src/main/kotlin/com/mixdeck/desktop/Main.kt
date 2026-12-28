package com.mixdeck.desktop

import com.formdev.flatlaf.FlatDarkLaf
import com.mixdeck.DeckLoader
import com.mixdeck.Placement
import com.mixdeck.Problems
import com.mixdeck.SongFetcher
import com.mixdeck.SongPick
import com.mixdeck.TrackStore
import com.mixdeck.YouTube
import com.mixdeck.engine.Analyzer
import com.mixdeck.engine.Deck
import com.mixdeck.engine.FxType
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Recordings
import com.mixdeck.engine.WavWriter
import com.mixdeck.engine.XfadeCurve
import com.mixdeck.ui.Console
import com.mixdeck.ui.MenuItem
import com.mixdeck.ui.Menus
import com.mixdeck.ui.TextMetrics
import com.mixdeck.ui.Tutorial
import com.mixdeck.ui.Tutorials
import java.awt.BorderLayout
import java.awt.Dimension
import java.awt.Graphics
import java.awt.Graphics2D
import java.awt.KeyboardFocusManager
import java.awt.Point
import java.awt.Rectangle
import java.awt.event.KeyEvent
import java.awt.event.MouseAdapter
import java.awt.event.MouseEvent
import java.awt.event.MouseWheelEvent
import java.awt.event.WindowAdapter
import java.awt.event.WindowEvent
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.Properties
import java.util.concurrent.CancellationException
import java.util.concurrent.Executors
import java.util.prefs.Preferences
import javax.swing.JFrame
import javax.swing.JOptionPane
import javax.swing.JPanel
import javax.swing.SwingUtilities
import javax.swing.Timer
import kotlin.concurrent.thread
import kotlin.system.exitProcess

fun main(args: Array<String>) {
    if (args.firstOrNull() == "--make-icons") {
        AppIcon.writeAll(File(args.getOrElse(1) { "icons" }))
        exitProcess(0)
    }
    // In-app update self-test (CI runs it on every OS): see UpdateSelfTest.
    when (args.firstOrNull()) {
        "--selftest-update", "--selftest-update-apply", "--selftest-updated" -> {
            System.setProperty("java.awt.headless", "true")
            val code = runCatching {
                when (args[0]) {
                    "--selftest-update" -> UpdateSelfTest.phase1(File(args[1]), File(args[2]))
                    "--selftest-update-apply" -> UpdateSelfTest.phase2(File(args[1]), File(args[2]))
                    else -> UpdateSelfTest.phase3(File(args[1]))
                }
            }.onFailure { it.printStackTrace() }.getOrDefault(1)
            exitProcess(code)
        }
    }
    if (args.firstOrNull() == "--selftest") {
        System.setProperty("java.awt.headless", "true")
        val ok = runCatching { SelfTest.run(File(args.getOrNull(1) ?: "selftest")) }.onFailure { it.printStackTrace() }.getOrDefault(false)
        exitProcess(if (ok) 0 else 1)
    }
    System.setProperty("apple.awt.application.name", "MixDeck")
    System.setProperty("apple.awt.application.appearance", "NSAppearanceNameDarkAqua")
    FlatDarkLaf.setup()
    SwingUtilities.invokeLater { App().show() }
}

/** Where MixDeck keeps its files on this computer. */
object Places {
    private val home = File(System.getProperty("user.home"))
    private val os = System.getProperty("os.name").lowercase()

    /** Downloaded songs and their analysis. */
    val data: File = when {
        os.contains("win") -> File(System.getenv("LOCALAPPDATA") ?: home.path, "MixDeck")
        os.contains("mac") -> File(home, "Library/Application Support/MixDeck")
        else -> File(System.getenv("XDG_DATA_HOME") ?: File(home, ".local/share").path, "mixdeck")
    }.apply { mkdirs() }

    /** Saved mixes, where music players and file browsers can find them. */
    val mixes: File = File(home, "Music/MixDeck").apply { mkdirs() }

    val temp: File = File(data, "tmp").apply { mkdirs() }
}

object Version {
    private val props = Properties().apply {
        Version::class.java.getResourceAsStream("/mixdeck-version.properties")?.use { load(it) }
    }
    val code = props.getProperty("versionCode", "1").toInt()
    val name: String = props.getProperty("versionName", "1.1")
    val platform: String = props.getProperty("platform", "")
}

class App : Console.Host {
    val mixer = Mixer(DesktopAudioOut.pickSampleRate())
    /** Key lock's first use mustn't make the sound stutter. */
    private val warmUp = thread(isDaemon = true, name = "warm up") { Deck.warmUp() }
    // (A step less than it needed the last time: that may have been one busy moment.)
    private val audio = DesktopAudioOut(mixer, ahead = Preferences.userRoot().node("mixdeck").getInt("soundAhead", 0) - 256)
    val store = TrackStore(Places.data)
    val suggester = com.mixdeck.Suggester(store) { f, p -> Ffmpeg.decode(f, progress = p) }
    /** Quick looks at YouTube songs for the Suggested tab: pieces and results in a cache folder, three at a time. */
    val quickLook = com.mixdeck.QuickLook(File(Places.data, "cache/quick"),
        { f, p -> Ffmpeg.decode(f, com.mixdeck.QuickPiece.SECONDS + 10, p) }, parallel = 3)
    /** Whether suggestions are got ready while a song plays (Settings). */
    @Volatile var getReady = true
    /** Gets suggestions ready while a song plays. */
    val ahead = com.mixdeck.ReadyAhead(store, suggester, quickLook, mixer, ::trackOn) { getReady }
    /** Finds the songs Auto DJ plays, in the Suggested tab's direction. */
    override val autoSongs = com.mixdeck.AutoPicker(store, suggester, quickLook, mixer, ::trackOn, { ahead },
        direction = { com.mixdeck.engine.Direction.entries[prefs.getInt("nextDirection", 0).coerceIn(0, 2)] },
        say = { text, deck -> console.say(text, deck, ms = 6000) },
        load = { pick, to -> songs.offer(pick, to) { console.autoDj.on } })
    /** Learns the user's taste from what the decks play. */
    private val follower = com.mixdeck.SetFollower(store)
    private val recorder = DesktopRecorder(mixer, Places.temp)
    private val prefs = Preferences.userRoot().node("mixdeck")
    /** The tutorial's songs on their way: "Downloading Air Force Ones… 37%", "Up next: Grillz". */
    private val tutLoading = arrayOfNulls<String>(2)
    private val deckTrackIds = arrayOfNulls<String>(2)
    /** The id of the song on [deck], or null. */
    fun trackOn(deck: Int): String? = deckTrackIds[deck]
    @Volatile private var saving: String? = null
    /** Small jobs with files, off the screen's thread. */
    private val files = Executors.newSingleThreadExecutor { r -> Thread(r, "MixDeck files").apply { isDaemon = true } }
    /** Gets picked songs onto the decks, downloading them while you carry on mixing. */
    private val songs: DeckLoader = DeckLoader(mixer, store, suggester, object : DeckLoader.Host {
        override fun later(ms: Long, f: () -> Unit) {
            if (ms <= 0) SwingUtilities.invokeLater(f) else Timer(ms.toInt()) { f() }.apply { isRepeats = false }.start()
        }
        override fun say(text: String, deck: Int, error: Boolean) = console.say(text, deck, error)
        override fun started() = autoSongs.loading()
        override fun put(deck: Int, id: String) { deckTrackIds[deck] = id }
        override fun autoPlays() = console.autoDj.atWork
        override fun loaded() = markLoaded()
        // The tutorial hides notices: its first step offers Try again instead.
        override fun failed(e: Throwable) { console.tutorial?.takeIf { it.index == 0 }?.let { it.failed = true; it.status = Menus.tutorialSongsFailed(Problems.explain(e), computer = true) } }
    }, computer = true) { f, p -> Ffmpeg.decode(f, progress = p) }

    /** No automatic update popups over the tutorial or a newcomer's Start card: the ☰ badge only. */
    val updater = DesktopUpdater(this, quiet = { console.tutorial != null || (console.newcomer && console.showStart()) })
    val frame = JFrame("MixDeck")
    private val panel = ConsolePanel()
    val console get() = panel.console

    fun show() {
        audio.start()
        restoreSettings()
        frame.defaultCloseOperation = JFrame.DO_NOTHING_ON_CLOSE
        frame.addWindowListener(object : WindowAdapter() {
            override fun windowClosing(e: WindowEvent) = quit()
            // Coming back to MixDeck: check for updates if 6 hours have passed since the last check.
            override fun windowActivated(e: WindowEvent) = updater.checkIfDue()
        })
        // ⌘Q and Quit in the Dock or the app menu on a Mac: the same as closing the window (save a
        // recording, put a waiting update in), instead of Java just ending. macOS only hears back
        // when MixDeck stays open: when it closes, a shut down or log out goes on.
        runCatching {
            val d = java.awt.Desktop.getDesktop()
            if (d.isSupported(java.awt.Desktop.Action.APP_QUIT_HANDLER)) {
                d.setQuitHandler { _, r ->
                    SwingUtilities.invokeLater {
                        // quit() doesn't return when MixDeck closes. Still here: Cancel was chosen, or
                        // MixDeck closes once the mix is saved (macOS hears then, see saveMixes).
                        try { quit() } finally { if (quitWhenSaved != null) systemQuit = r else r.cancelQuit() }
                    }
                }
            }
        }
        frame.contentPane.add(panel, BorderLayout.CENTER)
        frame.iconImages = listOf(16, 32, 64, 128, 256).map { AppIcon.render(it) }
        runCatching { java.awt.Taskbar.getTaskbar().iconImage = AppIcon.render(512) }
        // As it was left last time; at first as big as looks good, or as the screen allows.
        frame.minimumSize = Dimension(1100, 560)
        frame.addPropertyChangeListener("graphicsConfiguration") { frame.fitMinimum(frame.room()) } // (on another screen now)
        if (savedPlace()?.let { frame.placeBack(it) } != true) frame.place(WIDE, HIGH)
        if (prefs.getBoolean("windowFull", false)) frame.extendedState = JFrame.MAXIMIZED_BOTH
        frame.isVisible = true
        midiIn.start()
        installKeys()
        // Never loaded a song: the Start card welcomes a newcomer (songs saved by an older version count).
        console.newcomer = !prefs.getBoolean("everLoaded", false)
        if (console.newcomer) files.execute { if (store.all().isNotEmpty()) SwingUtilities.invokeLater { markLoaded() } }
        audio.error?.let { error(it) }
        recoverMixes()
        // A recording from a run that died just before this one still looks live: look again once it can't,
        // when nothing records or saves (so REC is never held up by it).
        Timer(61_000) { e -> if (saving == null && !recorder.recording) { recoverMixes(); (e.source as Timer).stop() } }.start()
        recorder.onFailed = { SwingUtilities.invokeLater { recordingFailed() } }
        runCatching { Install.cleanUp() }
        SwingUtilities.invokeLater { updater.welcomeBack(); updater.checkIfDue() }
        // MixDeck may stay open (and in front) for a whole set: look again once 6 hours have passed.
        Timer(30 * 60 * 1000) { updater.checkIfDue() }.start()
        Timer(2000) {
            if (audio.error != null) console.say(Menus.NO_SOUND, error = true)
            if (console.tutorial == null) follower.tick(mixer, console.autoDj.on, ::trackOn)
        }.start()
    }

    /** True while music is playing or a mix is being recorded: what "This stops the music" is about. */
    fun audible() = mixer.decks.any { it.playing } || recorder.recording

    /** True while music is playing or a mix is being recorded or saved (no popups then). */
    fun musicPlaying() = audible() || saving != null

    /** Quit was asked for while a mix was saving: MixDeck closes (restarting if true) once it's saved. */
    private var quitWhenSaved: Boolean? = null
    /** macOS's quit request (⌘Q, a shut down or log out) waiting for that save: answered if MixDeck stays open. */
    private var systemQuit: java.awt.desktop.QuitResponse? = null

    fun repaint() = panel.repaint()

    override fun updateReady() = updater.hasNews

    /**
     * Quits MixDeck (asking about an unsaved recording; waiting for a mix that's still saving).
     * [restart]: open again, e.g. to finish an update.
     */
    fun quit(restart: Boolean = false) {
        if (recorder.recording) {
            val r = JOptionPane.showConfirmDialog(frame, "You're recording. Save the mix before quitting?", "MixDeck",
                JOptionPane.YES_NO_CANCEL_OPTION)
            if (r == JOptionPane.CANCEL_OPTION || r == JOptionPane.CLOSED_OPTION) return
            // Saved in the background like REC held (the window keeps drawing, SAVING shows its progress).
            if (r == JOptionPane.YES_OPTION) stopRecord() else recorder.stop()?.delete()
        }
        if (saving != null) {
            quitWhenSaved = restart
            console.say("Saving your mix… MixDeck closes when it's saved")
            return
        }
        saveSettings()
        audio.stop()
        runCatching { prefs.putInt("soundAhead", audio.ahead) }
        updater.applyOnQuit(relaunch = restart)
        exitProcess(0)
    }

    // ------------------------------------------------------------------ the console view

    inner class ConsolePanel : JPanel() {
        val console = Console(mixer, this@App, computer = true)
        private val canvas = Java2DCanvas()
        var lastMouse = Point(0, 0)

        init {
            TextMetrics.current = Fonts
            isFocusable = true
            isDoubleBuffered = true
            // Redraw at display rate; the console animates (waveforms, meters, jog wheels).
            Timer(15) { repaint() }.start()
            val mouse = object : MouseAdapter() {
                override fun mousePressed(e: MouseEvent) {
                    requestFocusInWindow()
                    lastMouse = e.point
                    console.pointerDown(0, e.x.toFloat(), e.y.toFloat(), first = true)
                }
                override fun mouseDragged(e: MouseEvent) { lastMouse = e.point; console.pointerMove(0, e.x.toFloat(), e.y.toFloat()) }
                override fun mouseReleased(e: MouseEvent) = console.pointerUp(0)
                override fun mouseMoved(e: MouseEvent) { lastMouse = e.point }
                override fun mouseWheelMoved(e: MouseWheelEvent) {
                    console.wheel(e.x.toFloat(), e.y.toFloat(), (-e.preciseWheelRotation).toFloat())
                }
            }
            addMouseListener(mouse); addMouseMotionListener(mouse); addMouseWheelListener(mouse)
        }

        override fun paintComponent(g: Graphics) {
            val g2 = g as Graphics2D
            console.layout(width, height)
            canvas.begin(g2)
            console.draw(canvas)
        }
    }

    // ------------------------------------------------------------------ keyboard

    private val held = HashSet<Int>()

    private fun installKeys() {
        // A dialog opened from a key (N) takes the key-up: forget held keys when the window loses focus.
        frame.addWindowFocusListener(object : WindowAdapter() {
            // The key-up goes elsewhere: let go of held keys now (a CUE preview stops).
            override fun windowLostFocus(e: WindowEvent) { held.forEach { keyUp(it) }; held.clear() }
        })
        KeyboardFocusManager.getCurrentKeyboardFocusManager().addKeyEventDispatcher { e ->
            if (!frame.isFocused) return@addKeyEventDispatcher false
            when (e.id) {
                KeyEvent.KEY_PRESSED -> if (held.add(e.keyCode)) keyDown(e) else false
                KeyEvent.KEY_RELEASED -> { held.remove(e.keyCode); keyUp(e.keyCode) }
                else -> false
            }
        }
    }

    private inline fun act(crossinline f: Mixer.() -> Unit) = synchronized(mixer.lock) { mixer.f() }

    private val BASS_KEYS = listOf(KeyEvent.VK_S, KeyEvent.VK_D, KeyEvent.VK_F, KeyEvent.VK_G, KeyEvent.VK_J, KeyEvent.VK_K, KeyEvent.VK_L, KeyEvent.VK_SEMICOLON)

    /** Keyboard shortcuts (the labels show them, see [shortcut]). Returns true if the key did something. */
    private fun keyDown(e: KeyEvent): Boolean {
        val k = e.keyCode
        val a = 0; val b = 1
        // Ctrl+R (⌘R on a Mac) starts or stops recording: no hold needed with the modifier.
        if (k == KeyEvent.VK_R && (e.isControlDown || e.isMetaDown)) { if (console.allows("rec")) SwingUtilities.invokeLater { toggleRecord() }; return true }
        // Anything else with Ctrl, ⌘ or Alt belongs to the system (e.g. ⌘Q quits on a Mac).
        if (e.isControlDown || e.isMetaDown || e.isAltDown) return false
        // A control's key works when the control does: during the tutorial, only those it lights up.
        fun ok(control: String) = console.allows(control)
        when (k) {
            KeyEvent.VK_A -> if (ok("load0")) SwingUtilities.invokeLater { openLibrary(a) }
            KeyEvent.VK_B -> if (ok("load1")) SwingUtilities.invokeLater { openLibrary(b) }
            KeyEvent.VK_Q -> if (ok("cue0")) act { decks[a].cueDown(quantize) }
            KeyEvent.VK_W -> if (ok("play0")) play(a)
            KeyEvent.VK_E -> if (ok("sync0")) act { sync(a) }
            KeyEvent.VK_R -> if (ok("loop0_4")) act { decks[a].autoLoop(4.0, quantize) }
            KeyEvent.VK_T -> if (ok("fx0")) act { decks[a].fx.on = !decks[a].fx.on }
            KeyEvent.VK_1, KeyEvent.VK_2, KeyEvent.VK_3, KeyEvent.VK_4 ->
                if (ok("hc0_${k - KeyEvent.VK_1}")) act { decks[a].hotCue(k - KeyEvent.VK_1, quantize) }
            KeyEvent.VK_O -> if (ok("cue1")) act { decks[b].cueDown(quantize) }
            KeyEvent.VK_P -> if (ok("play1")) play(b)
            KeyEvent.VK_I -> if (ok("sync1")) act { sync(b) }
            KeyEvent.VK_U -> if (ok("loop1_4")) act { decks[b].autoLoop(4.0, quantize) }
            KeyEvent.VK_Y -> if (ok("fx1")) act { decks[b].fx.on = !decks[b].fx.on }
            KeyEvent.VK_7, KeyEvent.VK_8, KeyEvent.VK_9 ->
                if (ok("hc1_${k - KeyEvent.VK_7}")) act { decks[b].hotCue(k - KeyEvent.VK_7, quantize) }
            KeyEvent.VK_0 -> if (ok("hc1_3")) act { decks[b].hotCue(3, quantize) }
            KeyEvent.VK_OPEN_BRACKET -> if (ok("key0")) console.keyTapped(a)
            KeyEvent.VK_CLOSE_BRACKET -> if (ok("key1")) console.keyTapped(b)
            KeyEvent.VK_LEFT -> if (ok("xfader")) act { crossfader = (crossfader - 0.1f).coerceAtLeast(-1f) }
            KeyEvent.VK_RIGHT -> if (ok("xfader")) act { crossfader = (crossfader + 0.1f).coerceAtMost(1f) }
            KeyEvent.VK_DOWN -> if (ok("xfader")) act { crossfader = 0f }
            // Like the pads: press again to stop.
            KeyEvent.VK_Z, KeyEvent.VK_X, KeyEvent.VK_C, KeyEvent.VK_V -> {
                val n = listOf(KeyEvent.VK_Z, KeyEvent.VK_X, KeyEvent.VK_C, KeyEvent.VK_V).indexOf(k)
                if (ok("pad$n")) act { if (sampler.isPlaying(n)) sampler.stop(n) else sampler.trigger(n) }
            }
            // The instrument keys: the home row plays the eight notes of the song's key (and opens the keys).
            in BASS_KEYS -> if (console.tutorial == null) { console.bassOpen = true; console.bassDown(BASS_KEYS.indexOf(k)) }
            KeyEvent.VK_H -> console.helpMode = !console.helpMode
            // After the key event, so a dialog doesn't open inside the key dispatcher.
            KeyEvent.VK_F1 -> SwingUtilities.invokeLater { openGuide() }
            KeyEvent.VK_N -> if (ok("next")) SwingUtilities.invokeLater { suggestNext(console.nextPlan()) }
            KeyEvent.VK_M -> if (ok("mix")) console.mixTapped()
            KeyEvent.VK_5 -> if (ok("auto")) console.autoTapped()
            // Esc closes the labels first; only then the tutorial.
            KeyEvent.VK_ESCAPE -> if (console.helpMode) console.helpMode = false else console.tutorial = null
            else -> return false
        }
        return true
    }

    /** W / P: play or pause; on an empty deck, pick a song for it (like ▶ on the console). */
    private fun play(deck: Int) {
        if (!mixer.decks[deck].loaded && console.tutorial == null && arriving(deck) == null) SwingUtilities.invokeLater { openLibrary(deck) }
        else act { playPressed(deck) }
    }

    /** The key that does the same as the console control [key]: shown in a key cap under its label. */
    override fun shortcut(key: String) = Shortcuts.of(key)

    private fun keyUp(k: Int): Boolean {
        when (k) {
            KeyEvent.VK_Q -> act { decks[0].cueUp() }
            KeyEvent.VK_O -> act { decks[1].cueUp() }
            in BASS_KEYS -> console.bassUp(BASS_KEYS.indexOf(k))
            else -> return false
        }
        return true
    }

    // ------------------------------------------------------------------ loading songs

    /** LOAD: straight to the library. Picking asks first if the deck is playing (PickCheck). */
    override fun openLibrary(deck: Int) {
        // Suggestions follow the other deck's song, else the song being replaced.
        val after = listOf(1 - deck, deck).firstOrNull { mixer.decks[it].loaded }
        LibraryDialog(this, deck, after = after) { pick, placement -> fetchAndLoad(pick, placement) }.isVisible = true
    }

    override fun suggestNext(next: Console.NextPlan) {
        val after = next.after
        if (after == null) {
            val r = JOptionPane.showOptionDialog(frame,
                "Load a song on a deck first. Then NEXT suggests songs that fit after it:\n" +
                    "a key that blends, a tempo close enough to sync, and the energy you want.",
                "What to play next", JOptionPane.DEFAULT_OPTION, JOptionPane.INFORMATION_MESSAGE, null,
                arrayOf("Pick a song for deck A", "OK"), "Pick a song for deck A")
            if (r == 0) openLibrary(0)
            return
        }
        LibraryDialog(this, next.target, after = after, waiting = next.waiting, suggest = true) { pick, placement ->
            fetchAndLoad(pick, placement)
        }.isVisible = true
    }

    override fun deckStarted(deck: Int) {
        val id = deckTrackIds[deck] ?: return
        files.execute { store.markPlayed(id) }
        if (console.tutorial == null) ahead.songStarted(deck)
    }

    /** Gets [pick] where [placement] says, downloading it while the music carries on. Call on the Swing thread. */
    fun fetchAndLoad(pick: SongPick, placement: Placement) = songs.pick(pick, placement)

    override fun upNext(deck: Int): String? = songs.upNext(deck)

    /** A song loaded: from now on the Start card greets a returning user. */
    private fun markLoaded() {
        console.newcomer = false
        if (prefs.getBoolean("everLoaded", false)) return
        prefs.putBoolean("everLoaded", true)
        runCatching { prefs.flush() }
    }

    // ------------------------------------------------------------------ menus

    override fun deckMenu(deck: Int) {
        val d = mixer.decks[deck]
        // During the tutorial an empty deck's strip does nothing (its song is on the way).
        if (console.tutorial != null && !d.loaded) return
        // The song waiting for this deck, or downloading for it, comes first.
        val first = ArrayList<Pair<String, () -> Unit>>()
        songs.waiting(deck)?.let { title -> first += "Cancel up next: $title" to { songs.cancelNext(deck) } }
        songs.downloading(deck)?.let { title ->
            first += "Stop downloading \"$title\"" to { songs.stopDownload(deck) }
            first += "Pick another song" to { openLibrary(deck) }
        }
        if (!d.loaded) {
            if (first.isEmpty()) openLibrary(deck) else MenuDialog(frame, "Deck ${deckName(deck)}", first).isVisible = true
            return
        }
        val fx = d.fx
        fun grid(change: () -> Unit) {
            synchronized(mixer.lock) { change() }
            val id = deckTrackIds[deck]; val a = d.analysis
            if (id != null && a != null) runCatching { store.updateGrid(id, a) }
                .onFailure { console.say("Changed for now, but it couldn't be saved: ${it.message}", deck, error = true) }
        }
        MenuDialog(frame, "Deck ${deckName(deck)}: ${d.title}", first + listOf(
            "Double the BPM (${"%.1f".format(d.bpm * 2)})" to { grid { d.analysis?.let { if (it.bpm > 0) d.setAnalysis(it.withBpm(it.bpm * 2)) } } },
            "Halve the BPM (${"%.1f".format(d.bpm / 2)})" to { grid { d.analysis?.let { if (it.bpm > 0) d.setAnalysis(it.withBpm(it.bpm / 2)) } } },
            "Put the first beat here" to { grid { d.analysis?.let { d.setAnalysis(it.withBpm(if (it.bpm > 0) it.bpm else 120.0, d.positionSec)) } } },
            "Echo/flanger timing: ${beatsLabel(fx.beats)} beat" to { act { fx.beats = when (fx.beats) { 0.5 -> 0.75; 0.75 -> 1.0; 1.0 -> 0.25; else -> 0.5 } } },
            "Reset pitch to 0%" to { act { d.pitch = 0.0 } },
            "Eject" to { act { d.eject() }; deckTrackIds[deck] = null },
        )).isVisible = true
    }

    private fun beatsLabel(b: Double) = when (b) { 0.25 -> "¼"; 0.5 -> "½"; 0.75 -> "¾"; else -> "1" }

    /** ☰: the same short menu as the phone's (Menus.mainMenu). */
    override fun mainMenu() {
        val items = Menus.mainMenu(updater.menuLabel(), Version.name, computer = true).map { (item, label) ->
            label to when (item) {
                MenuItem.UPDATE -> { { updater.menuPick() } }
                MenuItem.LEARN -> { { startTutorial() } }
                MenuItem.HELP -> { { openGuide() } }
                MenuItem.MIXES -> { { MixesDialog(this).isVisible = true } }
                MenuItem.SETTINGS -> { { SettingsDialog(this).isVisible = true } }
                MenuItem.MIDI -> { { MidiDialog(this).isVisible = true } }
                MenuItem.CHECK -> { { updater.check(manual = true) } }
            }
        }
        MenuDialog(frame, Menus.title(Version.name), items).isVisible = true
    }

    /** Pick from a list (a pad's sound, the bass sound): click one or use the arrows and Enter. */
    override fun choose(title: String, items: List<Pair<String, String>>, current: Int, pick: (Int) -> Unit) {
        SwingUtilities.invokeLater {
            val rows = items.mapIndexed { i, (name, about) -> (if (i == current) "● " else "   ") + "$name  ·  $about" to { pick(i) } }
            MenuDialog(frame, title, rows, current).isVisible = true
        }
    }

    /** Help & guide (☰, F1, or the labels banner). */
    override fun openGuide() = SwingUtilities.invokeLater { HelpDialog(this).isVisible = true }

    /** Don't ask about split cue again until MixDeck is opened again. */
    private var splitCueAsked = false

    /** 🎧 went on while split cue is off: pre-listening needs it, so offer to turn it on. */
    override fun splitCueOff() {
        if (splitCueAsked) return
        splitCueAsked = true
        SwingUtilities.invokeLater {
            val c = JOptionPane.showOptionDialog(frame, Menus.SplitCue.MESSAGE, Menus.SplitCue.TITLE, JOptionPane.DEFAULT_OPTION,
                JOptionPane.QUESTION_MESSAGE, null, arrayOf(Menus.SplitCue.TURN_ON, Menus.SplitCue.NOT_NOW), Menus.SplitCue.TURN_ON)
            if (c == 0) { act { splitCue = true }; saveSettings() }
        }
    }

    /** Where the window was the last time it didn't fill the screen. */
    private fun savedPlace() = prefs.get("window", "").split(' ').mapNotNull { it.toIntOrNull() }.takeIf { it.size == 4 }?.let { Rectangle(it[0], it[1], it[2], it[3]) }

    internal fun saveSettings() {
        prefs.putFloat("master", mixer.master); prefs.putFloat("sampler", mixer.sampler.volume)
        prefs.putFloat("bassVol", mixer.bass.volume); prefs.put("bassSound", mixer.bass.sound.name); prefs.put("pads", mixer.sampler.encode())
        prefs.putBoolean("scratchCurve", mixer.curve == XfadeCurve.SCRATCH); prefs.putBoolean("quantize", mixer.quantize)
        prefs.putBoolean("keyLockA", mixer.decks[0].keyLock); prefs.putBoolean("keyLockB", mixer.decks[1].keyLock)
        prefs.putBoolean("splitCue", mixer.splitCue); prefs.putBoolean("quickKeys", mixer.quickKeys); prefs.putBoolean("getReady", getReady)
        prefs.putInt("mixBars", mixer.autoMix.bars)
        prefs.put("mixStyle", mixer.autoMix.style.name)
        if (frame.isShowing && frame.extendedState and JFrame.ICONIFIED == 0) {
            val full = frame.extendedState and JFrame.MAXIMIZED_BOTH == JFrame.MAXIMIZED_BOTH
            prefs.putBoolean("windowFull", full)
            val at = if (full) frame.placeWhenFull(savedPlace()) else frame.bounds
            prefs.put("window", "${at.x} ${at.y} ${at.width} ${at.height}")
        }
        runCatching { prefs.flush() }
    }

    override fun settingsChanged() = saveSettings()

    // ------------------------------------------------------------------ MIDI controllers

    /** A plugged-in DJ controller drives the console (☰ → MIDI controller… links its controls). */
    val midi by lazy {
        com.mixdeck.midi.MidiRouter(mixer, console,
            openLibrary = { d -> SwingUtilities.invokeLater { if (arriving(d) == null) openLibrary(d) } },
            next = { SwingUtilities.invokeLater { suggestNext(console.nextPlan()) } },
            record = { SwingUtilities.invokeLater { toggleRecord() } },
        ).also { r ->
            r.map = com.mixdeck.midi.MidiMap.decode(prefs.get("midiMap", ""))
            r.saveMap = { saveMidi() }
            r.onFirstNote = { console.say(com.mixdeck.ui.Menus.playingFromKeyboard(mixer.bass.sound.label), ms = 6000) }
            r.soundChanged = { console.say(com.mixdeck.ui.Menus.soundNow(mixer.bass.sound.label)); SwingUtilities.invokeLater { saveSettings() } }
        }
    }
    val midiIn by lazy {
        DesktopMidi(midi) { name -> console.say(midi.connected(name), ms = 8000) }
    }

    internal fun saveMidi() {
        prefs.put("midiMap", midi.map.encode())
        runCatching { prefs.flush() }
    }

    private fun restoreSettings() = synchronized(mixer.lock) {
        mixer.master = prefs.getFloat("master", 0.85f)
        mixer.sampler.volume = prefs.getFloat("sampler", 0.7f)
        mixer.bass.volume = prefs.getFloat("bassVol", 0.85f)
        mixer.bass.sound = com.mixdeck.engine.BassSound.values().firstOrNull { it.name == prefs.get("bassSound", "") } ?: com.mixdeck.engine.BassSound.FINGER
        mixer.sampler.assignAll(com.mixdeck.engine.Sampler.decode(prefs.get("pads", null)))
        mixer.curve = if (prefs.getBoolean("scratchCurve", false)) XfadeCurve.SCRATCH else XfadeCurve.SMOOTH
        mixer.quantize = prefs.getBoolean("quantize", true)
        mixer.decks[0].keyLock = prefs.getBoolean("keyLockA", Mixer.KEY_LOCK); mixer.decks[1].keyLock = prefs.getBoolean("keyLockB", Mixer.KEY_LOCK)
        mixer.splitCue = prefs.getBoolean("splitCue", false)
        mixer.quickKeys = prefs.getBoolean("quickKeys", true)
        getReady = prefs.getBoolean("getReady", true)
        mixer.autoMix.bars = prefs.getInt("mixBars", 8)
        mixer.autoMix.style = com.mixdeck.engine.AutoMix.Style.of(prefs.get("mixStyle", null))
    }

    // ------------------------------------------------------------------ tutorial

    override fun startTutorial() {
        val ask = Menus.tutorialStart(mixer.decks.any { it.playing }, recorder.recording,
            picksWaiting = songs.picksWaiting)
        if (ask != null && JOptionPane.showConfirmDialog(frame, ask, "Start the tutorial?",
                JOptionPane.OK_CANCEL_OPTION) != JOptionPane.OK_OPTION) return
        // A running recording is saved first, so the tutorial isn't recorded into the mix.
        if (recorder.recording) stopRecord()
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
            mixer.crossfader = 0f
        }
        deckTrackIds.fill(null)
        // No song picked earlier may land in the middle of the tutorial.
        songs.clear()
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
                        if (console.tutorial !== t) throw CancellationException("The tutorial was closed")
                        tutLoading[deck] = msg
                        t.status = "Song ${deck + 1} of 2 · $msg"
                    }
                    show("Getting ${song.title}…")
                    val id = SongFetcher.findOrDownload(store, song, ::show)
                    show("Loading onto deck ${deckName(deck)}…")
                    SwingUtilities.invokeLater {
                        if (console.tutorial === t) songs.load(id, Placement(deck, sync = false, Placement.When.REPLACE))
                        tutLoading[deck] = null
                    }
                }
                t.status = null
            } catch (e: Throwable) {
                for ((deck, _) in todo) if (deck >= current) tutLoading[deck] = null
                if (e is CancellationException || console.tutorial !== t) return@Thread
                t.status = Menus.tutorialSongsFailed(Problems.explain(e), computer = true)
                t.failed = true
            }
        }, "tutorial songs").apply { isDaemon = true }.start()
    }

    // ------------------------------------------------------------------ recording

    /** REC (or Ctrl+R / ⌘R): starts recording, or stops and saves it. */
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

    /** The recording couldn't be written any more (disk full): it stopped, so save what was recorded. */
    private fun recordingFailed() {
        if (!recorder.recording) return
        console.say(Menus.recordingStopped(recorder.seconds, computer = true), error = true)
        stopRecord()
    }

    /**
     * Recordings an earlier run never saved (MixDeck crashed or was forced to quit while recording,
     * or the save failed): saved now as "Recovered mix <when it started>". One another MixDeck
     * window is still recording is written to all the time, so it's left alone (so is one written to in the
     * last minute, so it runs again a minute after the start).
     */
    private fun recoverMixes() {
        val files = Recordings.leftovers(listOf(Places.temp), idleMs = 60_000)
        if (files.isNotEmpty()) saveMixes(files.map { it to "Recovered mix ${stamp(Recordings.startedAt(it) ?: it.lastModified())}" }, recovered = true)
    }

    /**
     * Saves recorded WAVs as mixes, one after the other, in the background (REC shows SAVING), and
     * says how each went. A WAV that can't be saved stays, and is tried again at the next start.
     */
    private fun saveMixes(mixes: List<Pair<File, String>>, recovered: Boolean = false) {
        saving = "SAVING"
        Thread({
            var ok = true
            for ((wav, name) in mixes) {
                // A recording cut off before it was closed gets a proper header first.
                val secs = runCatching { WavWriter.repair(wav) }.getOrDefault(0.0)
                if (secs < Menus.MIN_RECORDING_SECONDS) { wav.delete(); continue }
                val r = runCatching { MixFiles.save(wav, name) { p -> saving = "${(p * 100).toInt()}%" } }
                ok = ok && r.isSuccess
                SwingUtilities.invokeLater {
                    r.onSuccess { f ->
                        console.say(if (recovered) Menus.recoveredMix(f.nameWithoutExtension, secs) else Menus.savedMix(f.nameWithoutExtension, secs), ms = 6000)
                    }.onFailure { console.say(Menus.saveFailed(it.message), error = true) }
                }
            }
            saving = null
            SwingUtilities.invokeLater {
                // Quit (or "Restart now") was chosen while it saved: now it can. Not after a failure,
                // so the error can be read (and a Mac's shut down waits for you).
                val restart = quitWhenSaved
                quitWhenSaved = null
                if (restart != null && ok) quit(restart)
                systemQuit?.cancelQuit()
                systemQuit = null
            }
        }, "save mix").start()
    }

    override fun recording() = recorder.recording
    override fun recordSeconds() = recorder.seconds
    override fun loadingText(deck: Int) = arriving(deck) ?: autoSongs.finding(deck)

    /** A song is downloading or loading for [deck]: how far it is, or null. */
    private fun arriving(deck: Int): String? = songs.loading(deck) ?: tutLoading[deck]

    override fun savingText() = saving

    // ------------------------------------------------------------------ helpers

    fun error(msg: String) = JOptionPane.showMessageDialog(frame, msg, "MixDeck", JOptionPane.ERROR_MESSAGE)
    fun info(title: String, msg: String) = JOptionPane.showMessageDialog(frame, msg, title, JOptionPane.INFORMATION_MESSAGE)
    private fun deckName(i: Int) = if (i == 0) "A" else "B"
    private fun stamp(ms: Long = System.currentTimeMillis()) = SimpleDateFormat("d MMM yyyy HH.mm", Locale.getDefault()).format(Date(ms))

    companion object {
        init { YouTube.init() }
    }
}

/** Opens a file or folder with the computer's default app. */
fun openFile(f: File) {
    runCatching { java.awt.Desktop.getDesktop().open(f) }.onFailure {
        // Linux without a desktop integration: try xdg-open.
        runCatching { ProcessBuilder("xdg-open", f.path).start() }
    }
}

fun browse(url: String) {
    runCatching { java.awt.Desktop.getDesktop().browse(java.net.URI(url)) }.onFailure {
        runCatching { ProcessBuilder("xdg-open", url).start() }
    }
}
