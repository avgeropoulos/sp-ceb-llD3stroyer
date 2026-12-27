package com.mixdeck.desktop

import com.mixdeck.NextSongs
import com.mixdeck.QuickBoard
import com.mixdeck.QuickPiece
import com.mixdeck.Ranked
import com.mixdeck.SongPick
import com.mixdeck.engine.Direction
import com.mixdeck.ui.KeyDisplay
import java.awt.BorderLayout
import java.awt.CardLayout
import java.awt.Color
import java.awt.Component
import java.awt.Dimension
import java.awt.FlowLayout
import java.awt.Font
import java.awt.event.MouseAdapter
import java.awt.event.MouseEvent
import java.util.prefs.Preferences
import javax.swing.AbstractAction
import javax.swing.BorderFactory
import javax.swing.DefaultListModel
import javax.swing.JButton
import javax.swing.JComboBox
import javax.swing.JEditorPane
import javax.swing.JLabel
import javax.swing.JList
import javax.swing.JPanel
import javax.swing.JPopupMenu
import javax.swing.JProgressBar
import javax.swing.JScrollPane
import javax.swing.JTabbedPane
import javax.swing.KeyStroke
import javax.swing.ListCellRenderer
import javax.swing.ListSelectionModel
import javax.swing.SwingUtilities
import javax.swing.Timer
import kotlin.math.abs

/**
 * The library's "Suggested" tab: songs to play after the one on deck [after], best first, each with
 * the reason why. First one the user has mixed after it before, if any, then mainly songs found on YouTube
 * and given a quick listen ([NextSongs]), then a smaller section of songs already on this computer. "Not for me" (the button, a right-click or
 * Delete) hides a song for good and teaches MixDeck the user's taste; so does what they load.
 *
 * [pick] gets the song (the library asks where it goes if the deck is playing, and adds SYNC; a
 * YouTube song downloads on the deck) and closes the dialog, unless the user thinks better of it. It
 * starts the first time it's shown ([start]). [searchYouTube] switches to the YouTube tab (from the empty card).
 */
class SuggestedPanel(
    private val app: App,
    private val deck: Int,
    private val after: Int?,
    waiting: Boolean,
    private val setStatus: (String) -> Unit,
    private val searchYouTube: () -> Unit,
    private val pick: (SongPick) -> Unit,
) : JPanel(BorderLayout(6, 6)) {

    /**
     * One row: a YouTube song ([yt]), a song on this computer ([s]; [onDeck] = already waiting on
     * the deck), or a section heading ([heading]).
     */
    private data class Item(
        val s: Ranked? = null, val onDeck: Boolean = false,
        val yt: QuickBoard.Row? = null, val heading: String? = null,
    ) {
        val key get() = heading?.let { "h:$it" } ?: yt?.let { "yt:" + it.r.id } ?: "lib:" + s!!.track.id
        /** What [NextSongs] calls the song. */
        val id get() = yt?.r?.id ?: s?.track?.id
        val title get() = yt?.r?.title ?: s?.track?.title ?: ""
        val artist get() = yt?.r?.artist ?: s?.track?.artist ?: ""
        /** Its place and the reasons, also before anybody has listened to it. */
        val rated get() = s?.rated ?: yt?.rated
        /** How it mixes, once that's known. */
        val fit get() = s?.s ?: yt?.s
        /** It can be loaded, or refused. */
        val choosable get() = heading == null && !onDeck
    }

    private val prefs = Preferences.userRoot().node("mixdeck")
    private val deckName = if (deck == 0) "A" else "B"
    private val model = DefaultListModel<Item>()
    private val list = JList(model)
    private val details = JEditorPane("text/html", "").apply { isEditable = false; isOpaque = false }
    private val cards = CardLayout()
    private val center = JPanel(cards)
    private val emptyText = JLabel("", JLabel.CENTER)
    private val emptySearch = JButton("Search YouTube").apply { addActionListener { searchYouTube() } }
    /** The empty card: what's wrong and, when there's nothing to suggest, a way on. */
    private val empty = JPanel(java.awt.GridBagLayout()).apply {
        val c = java.awt.GridBagConstraints().apply { gridx = 0; insets = java.awt.Insets(6, 6, 6, 6) }
        add(emptyText, c); add(emptySearch, c)
    }
    private val direction = JComboBox(arrayOf("Keep the vibe", "Build up ↑", "Cool down ↓"))
    private val progress = JProgressBar().apply { isVisible = false; isStringPainted = false }
    private val stop = JButton("Stop").apply { isVisible = false }
    private val find = JButton("More like this").apply { toolTipText = "Another batch of songs like this one from YouTube." }
    private val twists = JButton("Find twists").apply {
        toolTipText = "Songs from another style or era that still mix in: same tempo (or half/double), a key next door, similar energy."
    }
    private val load = JButton("Load on Deck $deckName").apply { isEnabled = false }
    private val refuse = JButton("Not for me").apply {
        isEnabled = false; toolTipText = "Never suggest this song again, and fewer songs like it (Delete)."
    }
    private val undo = JButton("Undo").apply { isVisible = false }
    private val songs: NextSongs?
    /** This tab's status line, shown whenever the tab is. */
    var status = HINT; private set
    private var started = false

    init {
        border = BorderFactory.createEmptyBorder(10, 10, 10, 10)
        val store = app.store
        val seed = after?.let { app.trackOn(it) }?.let(store::get)
        val waitingTrack = if (waiting) app.trackOn(deck)?.let(store::get) else null
        direction.selectedIndex = prefs.getInt("nextDirection", 0).coerceIn(0, 2)
        // (Just after a MIX it may still be on its way back to its own tempo: that's the one to go by.)
        val change = after?.let(app.mixer.autoMix::changeAhead) ?: 0.0
        songs = seed?.let {
            NextSongs(store, app.suggester, it, change,
                onDecks = (0..1).mapNotNull(app::trackOn).toSet(), waiting = waitingTrack,
                direction = Direction.entries[direction.selectedIndex], quick = app.quickLook,
                keyLock = app.mixer.keysLocked, keyShift = app.mixer.decks[after!!].keyShift) { s -> SwingUtilities.invokeLater { show(s) } }
        }

        // Top: what the suggestions follow, and the direction.
        val header = JLabel(seed?.let {
            "<html>After <b>${LibraryDialog.esc(it.title)}</b> <span style='color:#9a9aa8'>" +
                LibraryDialog.esc(listOfNotNull(it.artist.ifEmpty { null },
                    if (it.bpm > 0) "%.0f BPM".format(it.bpm * (1 + change)) else null,
                    songs?.state?.seedKey).joinToString(" · ")) + "</span></html>"
        } ?: "Nothing is playing yet")
        header.font = header.font.deriveFont(14f)
        val top = JPanel(BorderLayout(8, 0))
        top.add(header, BorderLayout.CENTER)
        top.add(JPanel(FlowLayout(FlowLayout.RIGHT, 6, 0)).apply { add(JLabel("Direction:")); add(direction) }, BorderLayout.EAST)
        top.add(JPanel(BorderLayout()).apply {
            // Its place stays when it goes, so the rows below never move under the mouse.
            border = BorderFactory.createEmptyBorder(6, 0, 0, 0); preferredSize = Dimension(10, 12)
            add(progress, BorderLayout.CENTER)
        }, BorderLayout.SOUTH)
        add(top, BorderLayout.NORTH)

        // Middle: the list (or an empty-state message) and the reasons for the selected song.
        list.selectionMode = ListSelectionModel.SINGLE_SELECTION
        list.fixedCellHeight = -1 // headings are shorter than songs
        list.cellRenderer = Cell()
        emptyText.foreground = Color(0xB0, 0xB0, 0xBC)
        center.add(JScrollPane(list), "list")
        center.add(empty, "empty")
        add(JPanel(BorderLayout(6, 6)).apply {
            add(center, BorderLayout.CENTER)
            add(JScrollPane(details).apply { preferredSize = Dimension(100, 130); border = BorderFactory.createEmptyBorder() }, BorderLayout.SOUTH)
        }, BorderLayout.CENTER)

        // Bottom: more like this, twists, stop (while it searches), not for me, load. (SYNC is in the library's status row, on every tab.)
        add(JPanel(BorderLayout()).apply {
            add(JPanel(FlowLayout(FlowLayout.LEFT, 6, 0)).apply { add(find); add(twists); add(stop) }, BorderLayout.WEST)
            add(JPanel(FlowLayout(FlowLayout.RIGHT, 6, 0)).apply { add(undo); add(refuse); add(load) }, BorderLayout.EAST)
        }, BorderLayout.SOUTH)

        list.addListSelectionListener { if (!filling) chosen = true; showDetails(list.selectedValue) }
        list.addMouseListener(object : MouseAdapter() {
            override fun mousePressed(e: MouseEvent) { pressed = true; settle.stop(); menu(e) }
            override fun mouseReleased(e: MouseEvent) { settle.restart(); menu(e) }
            override fun mouseClicked(e: MouseEvent) { if (e.clickCount == 2 && SwingUtilities.isLeftMouseButton(e)) load(list.selectedValue) }
        })
        fun key(k: String, name: String, f: () -> Unit) {
            list.getInputMap().put(KeyStroke.getKeyStroke(k), name)
            list.actionMap.put(name, object : AbstractAction() { override fun actionPerformed(e: java.awt.event.ActionEvent?) = f() })
        }
        key("ENTER", "pick") { load(list.selectedValue) }
        key("DELETE", "refuse") { refuse(list.selectedValue) }
        load.addActionListener { load(list.selectedValue) }
        refuse.addActionListener { refuse(list.selectedValue) }
        undo.addActionListener { songs?.undoNotForMe() }
        direction.addActionListener {
            prefs.putInt("nextDirection", direction.selectedIndex)
            songs?.setDirection(Direction.entries[direction.selectedIndex])
        }
        stop.addActionListener { songs?.stop(); setStatus("Stopping…") }
        find.isEnabled = songs != null
        find.addActionListener { songs?.moreLikeThis() }
        twists.isEnabled = songs != null
        twists.addActionListener { songs?.findTwists() }

        if (songs == null) {
            emptyText.text = "<html><div style='text-align:center;width:420px'>Load a song on a deck first.<br><br>" +
                "Then this tab finds songs on YouTube to play after it: songs whose key, tempo and energy fit.</div></html>"
            emptySearch.isVisible = false
            cards.show(center, "empty")
            direction.isEnabled = false
        }
    }

    /** Starts checking songs: the first time the tab is shown, not when the library opens. */
    fun start() {
        if (started) return
        started = true
        app.ahead.tabOpens()
        songs?.let { it.start(); showProgress(it.state) } // at once: the status line opens with what's going on
    }

    /** Call when the dialog closes. */
    fun close() {
        settle.stop()
        taking?.let { songs?.picked(it) }
        songs?.close()
    }

    private val selected get() = (parent as? JTabbedPane)?.selectedComponent === this

    /** The rows shown now: progress ticks that don't change them leave the list alone (a click mid-update isn't lost). */
    private var shownItems: List<Item>? = null
    /** The user picked a row out: it stays selected while the list re-sorts. Until then the best song is. */
    private var chosen = false
    /** The list is being filled: a new selection isn't the user's doing. */
    private var filling = false
    /** The song being taken: once the dialog closes on it, it counts as picked. */
    private var taking: String? = null

    /**
     * A mouse button is down on the list, or was a moment ago: rows stay where they are, so the
     * second click of a double-click can't land on another song. What arrived meanwhile shows after.
     */
    private var pressed = false
    private var late: NextSongs.State? = null
    private val settle = Timer(CLICK_MS) { pressed = false; late?.let { late = null; showRows(it) } }.apply { isRepeats = false }

    private fun show(s: NextSongs.State) {
        if (pressed) late = s else { late = null; showRows(s) }
        showProgress(s)
    }

    private fun showRows(s: NextSongs.State) {
        val lib = listOfNotNull(s.waiting?.let { Item(it, onDeck = true) }) + s.list.take(LIBRARY_SHOWN).map { Item(it) }
        val items = listOfNotNull(s.again?.let { Item(it) }) +
            (if (s.youtube.isNotEmpty()) listOf(Item(heading = "From YouTube")) + s.youtube.map { Item(yt = it) } else emptyList()) +
            (if (lib.isNotEmpty()) listOf(Item(heading = "Already on this computer")) + lib else emptyList())
        if (items != shownItems) {
            shownItems = items
            val keep = list.selectedValue?.key
            val was = list.selectedIndex
            filling = true
            model.clear()
            items.forEach { model.addElement(it) }
            val rows = items.indices.filter { items[it].heading == null }
            val same = items.indexOfFirst { it.key == keep }
            // A chosen row that's gone ("Not for me") hands over to the one that took its place.
            val at = when { !chosen -> rows.firstOrNull(); same >= 0 -> same; else -> rows.firstOrNull { it >= was } ?: rows.lastOrNull() }
            if (at != null) list.selectedIndex = at
            filling = false
        }
        if (model.isEmpty) {
            emptySearch.isVisible = !s.busy
            emptyText.text = "<html><div style='text-align:center;width:420px'>" + when {
                s.finding != null -> "Asking YouTube for songs that fit…"
                s.checking != null -> "Checking your songs…"
                s.youtubeOn -> (s.note?.let { LibraryDialog.esc(it) + "<br><br>" } ?: "") +
                    "Click <b>More like this</b> to ask YouTube again, or <b>Find twists</b> for songs from another style that still mix in."
                else -> "No other songs on this computer yet."
            } + "</div></html>"
            cards.show(center, "empty")
        } else cards.show(center, "list")
        undo.isVisible = s.hidden != null
        s.hidden?.let { undo.text = "Bring back \"$it\"" }
    }

    private fun showProgress(s: NextSongs.State) {
        progress.isVisible = s.busy; stop.isVisible = s.busy
        val bar = s.listening ?: s.checking
        if (bar != null && s.finding == null) { progress.isIndeterminate = false; progress.maximum = bar.total; progress.value = bar.done }
        else progress.isIndeterminate = s.finding != null
        find.isEnabled = s.finding == null
        twists.isEnabled = s.finding == null
        status = s.finding
            ?: s.listening?.let { "Listening to songs on YouTube… ${minOf(it.done + 1, it.total)} of ${it.total}" }
            ?: s.checking?.let { "Checking your songs for key and energy… ${it.done + 1} of ${it.total}: ${it.title}" }
            ?: s.note ?: HINT
        if (selected) setStatus(status)
    }

    private fun showDetails(item: Item?) {
        load.isEnabled = item?.choosable == true
        refuse.isEnabled = item?.choosable == true
        val r = item?.rated
        if (item == null || r == null) { details.text = ""; return }
        fun hex(c: Int) = "#%06x".format(c and 0xFFFFFF)
        val yt = item.yt
        val html = StringBuilder("<html><body style='font-family:sans-serif;font-size:12px;color:#e6e6ec'>")
        html.append("<b>${LibraryDialog.esc(item.title)}</b>")
        if (r.heard) html.append(" &nbsp;<span style='color:#ffd54f'>${stars(r.stars)}</span> &nbsp;<span style='color:#9a9aa8'>${r.score.toInt()}/100</span>")
        else if (item.artist.isNotEmpty()) html.append(" &nbsp;<span style='color:#9a9aa8'>${LibraryDialog.esc(item.artist)}</span>")
        if (item.onDeck) html.append(" &nbsp;<span style='color:#9a9aa8'>(already on deck $deckName)</span>")
        yt?.twist?.let { html.append("<br><span style='color:$TWIST_HTML'><b>${LibraryDialog.esc(it)}</b></span>" +
            " <span style='color:#9a9aa8'>A different style that still mixes in: try it for a surprise.</span>") }
        for (x in r.reasons) {
            val c = if (x.good) 0x00E676 else 0xFF8A65
            html.append("<br><span style='color:${hex(c)}'>${if (x.good) "✓" else "✗"}</span> ${LibraryDialog.esc(x.text)}")
        }
        if (yt != null) html.append("<br><span style='color:#77778a'>" + when {
            yt.s != null -> "From a quick listen to ${QuickPiece.WHAT}. Loading it downloads the whole song."
            yt.status == QuickBoard.Status.CHECKING -> "Listening to ${QuickPiece.WHAT}, to see how it mixes…"
            else -> "Couldn't listen to this one, so its key and tempo aren't known. You can still load it."
        } + "</span>")
        details.text = html.append("</body></html>").toString()
        details.caretPosition = 0
    }

    private fun load(item: Item?) {
        if (item == null || !item.choosable) return
        val r = item.yt?.r
        // The library may still ask where it goes: only a song that's really taken closes the dialog.
        taking = item.id
        if (r == null) pick(SongPick.Saved(item.s!!.track.id, item.s.track.title))
        else {
            // Downloaded meanwhile (e.g. on the other deck): it loads at once.
            val id = "yt_" + r.id
            pick(if (app.store.has(id)) SongPick.Saved(id, app.store.get(id)?.title ?: r.title) else SongPick.YouTube(r.url, r.id, r.title, r.artist, r.durationSec))
        }
        taking = null
    }

    private fun refuse(item: Item?) { if (item != null && item.choosable) { chosen = true; songs?.notForMe(item.id!!) } }

    /** The right-click menu, for the row under the mouse. */
    private fun menu(e: MouseEvent) {
        if (!e.isPopupTrigger) return
        val i = list.locationToIndex(e.point)
        if (i < 0 || list.getCellBounds(i, i)?.contains(e.point) != true) return
        val item = model[i]
        if (!item.choosable) return
        list.selectedIndex = i
        JPopupMenu().apply {
            add("Load on Deck $deckName").addActionListener { load(item) }
            add("Not for me").addActionListener { refuse(item) }
            show(list, e.x, e.y)
        }
    }

    /** One suggestion: stars · title, artist, length, and the reason under them · key move, tempo change, energy. */
    private inner class Cell : JPanel(BorderLayout(10, 0)), ListCellRenderer<Item> {
        private val starsL = JLabel().apply { preferredSize = Dimension(84, 20); foreground = Color(0xFF, 0xD5, 0x4F); font = font.deriveFont(15f) }
        private val text = JLabel()
        private val keyChip = JLabel("", JLabel.CENTER).apply {
            isOpaque = true; foreground = Color.BLACK; font = font.deriveFont(Font.BOLD, 12f)
            border = BorderFactory.createEmptyBorder(3, 8, 3, 8)
        }
        private val tempo = JLabel("", JLabel.RIGHT).apply { preferredSize = Dimension(64, 20) }
        private val energy = JLabel("", JLabel.RIGHT).apply { preferredSize = Dimension(84, 20) }
        private val facts = JPanel(FlowLayout(FlowLayout.RIGHT, 10, 8)).apply { isOpaque = false; add(keyChip); add(tempo); add(energy) }

        /** [s] shortened to [room] pixels, with "…" for what's missing. */
        private fun cut(s: String, font: Font, room: Int): String {
            val fm = getFontMetrics(font)
            if (fm.stringWidth(s) <= room) return s
            var n = s.length
            while (n > 0 && fm.stringWidth(s.take(n).trimEnd() + "…") > room) n--
            return if (n == 0) "" else s.take(n).trimEnd() + "…"
        }

        /** Two lines that never wrap: the title and who it's by, then the reason. */
        private fun write(item: Item, width: Int) {
            val yt = item.yt
            val (badge, colour) = when { item.onDeck -> "ON DECK $deckName NOW" to "#1de9b6"; yt?.twist != null -> "TWIST" to TWIST_HTML; else -> "" to "" }
            val small = listOfNotNull(item.artist.ifEmpty { null }, yt?.r?.durationSec?.let { LibraryDialog.fmt(it) }?.ifEmpty { null }).joinToString(" · ")
            val room = (if (width > 0) width else 860) - 20 - starsL.preferredSize.width - 20 - (if (facts.isVisible) facts.preferredSize.width else 0) - 12
            val bold = text.font.deriveFont(Font.BOLD)
            val gap = getFontMetrics(text.font).stringWidth("   ")
            val left = room - if (badge.isEmpty()) 0 else getFontMetrics(text.font).stringWidth(badge) + gap
            val title = cut(item.title, bold, left)
            val by = cut(small, text.font, left - getFontMetrics(bold).stringWidth(title) - gap).takeIf { it.length > 3 || it == small } ?: ""
            text.text = "<html><nobr>" + (if (badge.isEmpty()) "" else "<span style='color:$colour'>$badge</span> &nbsp;") +
                "<b>${LibraryDialog.esc(title)}</b> &nbsp;<span style='color:#9a9aa8'>${LibraryDialog.esc(by)}</span></nobr><br>" +
                "<nobr><span style='color:${if (yt?.twist != null) TWIST_HTML else "#c8c8d0"}'>${LibraryDialog.esc(cut(item.rated!!.why, text.font, room))}</span></nobr></html>"
        }

        init {
            border = BorderFactory.createEmptyBorder(4, 10, 4, 10)
            add(starsL, BorderLayout.WEST)
            add(text, BorderLayout.CENTER)
            add(facts, BorderLayout.EAST)
        }

        private val heading = JLabel().apply { border = BorderFactory.createEmptyBorder(8, 10, 2, 10); foreground = Color(0x9A, 0x9A, 0xA8) }

        override fun getListCellRendererComponent(l: JList<out Item>, item: Item, index: Int, selected: Boolean, focus: Boolean): Component {
            item.heading?.let {
                heading.text = "<html><b>${LibraryDialog.esc(it.uppercase())}</b></html>"
                return heading
            }
            val s = item.fit
            val yt = item.yt
            background = if (selected) l.selectionBackground else l.background
            preferredSize = Dimension(10, 54)
            facts.isVisible = s != null
            if (s == null) {
                starsL.text = if (yt!!.status == QuickBoard.Status.CHECKING) "analysing…" else "not checked"
                starsL.foreground = Color(0x9A, 0x9A, 0xA8); starsL.font = starsL.font.deriveFont(12f)
                write(item, l.width)
                return this
            }
            starsL.text = stars(item.rated!!.stars); starsL.foreground = Color(0xFF, 0xD5, 0x4F); starsL.font = starsL.font.deriveFont(15f)
            keyChip.text = KeyDisplay.moveLabel(s, showFrom = songs?.state?.seedKey != null)
            keyChip.background = Color(KeyDisplay.moveColor(s) ?: 0xFF5A5A66.toInt())
            val pct = Math.round(s.pitchToSync * 1000) / 10.0 // rounded first, so there's no "−0.0%"
            tempo.text = if (s.track.bpm > 0) "%+.1f%%".format(pct).replace('-', '−') else "no beat"
            // With key lock voices stay natural, so more tempo change is fine.
            val room = if (app.mixer.keysLocked) 1.6 else 1.0
            tempo.foreground = when { abs(pct) >= 10 * room -> Color(0xFF, 0x52, 0x52); abs(pct) >= 6 * room -> Color(0xFF, 0xB3, 0x00); else -> Color(0xE6, 0xE6, 0xEC) }
            energy.text = energyText(songs?.state?.seed?.energy ?: Float.NaN, s.track.energy)
            write(item, l.width)
            return this
        }
    }

    companion object {
        const val HINT = "Best first. Double-click a song to load it. Keys are on the key wheel (Camelot): next-door keys mix smoothly."

        /** Songs on this computer shown under the YouTube ones. */
        const val LIBRARY_SHOWN = 10

        /** After a click rows stay put this long, for a second one. */
        const val CLICK_MS = 600

        /** The twist badge's colour. */
        const val TWIST_HTML = "#ff80ab"

        fun stars(n: Int) = "★".repeat(n.coerceIn(0, 5)) + "☆".repeat(5 - n.coerceIn(0, 5))

        /** "energy 7 ↑" against the playing song's energy. */
        fun energyText(now: Float, e: Float): String {
            if (e.isNaN()) return "energy ?"
            val arrow = when { now.isNaN() -> ""; e - now >= 0.5f -> " ↑"; now - e >= 0.5f -> " ↓"; else -> " →" }
            return "energy ${Math.round(e)}$arrow"
        }
    }
}
