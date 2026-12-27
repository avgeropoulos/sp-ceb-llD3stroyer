package com.mixdeck.desktop

import com.mixdeck.ui.Guide
import com.mixdeck.ui.Menus
import java.awt.BorderLayout
import java.awt.FlowLayout
import java.io.File
import java.text.DateFormat
import java.util.Date
import javax.swing.BorderFactory
import javax.swing.DefaultListModel
import javax.swing.JButton
import javax.swing.JDialog
import javax.swing.JEditorPane
import javax.swing.JLabel
import javax.swing.JList
import javax.swing.JOptionPane
import javax.swing.JPanel
import javax.swing.JScrollPane
import javax.swing.SwingUtilities

/** A list of choices, like the phone's menus. Click one (or press Enter) to pick it; Esc closes. It opens where [current], the one that's picked now, is in sight. */
class MenuDialog(owner: java.awt.Frame, title: String, items: List<Pair<String, () -> Unit>>, current: Int = -1) : JDialog(owner, title, true) {
    init {
        val list = JList(items.map { it.first }.toTypedArray()).apply {
            fixedCellHeight = 38; visibleRowCount = items.size
            border = BorderFactory.createEmptyBorder(6, 6, 6, 6)
            font = font.deriveFont(14f)
        }
        fun pick() {
            val i = list.selectedIndex
            if (i < 0) return
            dispose()
            SwingUtilities.invokeLater { items[i].second() }
        }
        list.addMouseListener(object : java.awt.event.MouseAdapter() {
            // (One that opens while a pad is held can get the end of that press: it picks nothing. Nor does another button.)
            private var pressed = false
            override fun mousePressed(e: java.awt.event.MouseEvent) { pressed = SwingUtilities.isLeftMouseButton(e) }
            override fun mouseReleased(e: java.awt.event.MouseEvent) { if (pressed && SwingUtilities.isLeftMouseButton(e)) pick() }
        })
        list.getInputMap().put(javax.swing.KeyStroke.getKeyStroke("ENTER"), "pick")
        list.actionMap.put("pick", object : javax.swing.AbstractAction() { override fun actionPerformed(e: java.awt.event.ActionEvent?) = pick() })
        rootPane.registerKeyboardAction({ dispose() }, javax.swing.KeyStroke.getKeyStroke("ESCAPE"), javax.swing.JComponent.WHEN_IN_FOCUSED_WINDOW)
        // It scrolls when the screen is lower than that.
        contentPane.add(JScrollPane(list, JScrollPane.VERTICAL_SCROLLBAR_AS_NEEDED, JScrollPane.HORIZONTAL_SCROLLBAR_NEVER).apply { border = null })
        pack()
        place(maxOf(width + SCROLL_BAR, 460), height)
        if (current in items.indices) {
            validate(); list.selectedIndex = current
            list.scrollRectToVisible(list.getCellBounds(maxOf(0, current - 2), minOf(items.size - 1, current + 2)))
        }
    }
}

/** Room for a scroll bar. */
internal const val SCROLL_BAR = 12

/** Saved mixes in ~/Music/MixDeck. */
object MixFiles {
    fun list(): List<File> = Places.mixes.listFiles { f -> f.isFile && f.extension.lowercase() in setOf("m4a", "wav", "mp3") }
        .orEmpty().sortedByDescending { it.lastModified() }

    /**
     * Saves a recorded WAV as "[name].m4a" (falls back to WAV if encoding fails). Deletes [wav] once
     * it's saved; if saving fails, [wav] stays (it's saved at the next start), so the mix is never lost.
     */
    fun save(wav: File, name: String, progress: (Float) -> Unit): File {
        val clean = clean(name)
        val out = unique(clean, "m4a")
        val saved = try {
            Ffmpeg.wavToM4a(wav, out, progress); out
        } catch (e: Throwable) {
            out.delete()
            val copy = unique(clean, "wav")
            try { wav.copyTo(copy) } catch (e2: Throwable) { copy.delete(); throw e2 }
            copy
        }
        wav.delete()
        return saved
    }

    fun rename(f: File, name: String): Boolean = f.renameTo(unique(clean(name), f.extension))

    private fun clean(s: String) = s.trim().replace(Regex("""[\\/:*?"<>|]"""), "-").ifEmpty { "Mix" }

    private fun unique(name: String, ext: String): File {
        var f = File(Places.mixes, "$name.$ext"); var n = 2
        while (f.exists()) { f = File(Places.mixes, "$name ($n).$ext"); n++ }
        return f
    }
}

/** Your recorded mixes: play (in your music player), show in folder, rename, delete. */
class MixesDialog(private val app: App) : JDialog(app.frame, "My mixes", true) {
    private val model = DefaultListModel<Item>()
    private val list = JList(model).apply { fixedCellHeight = 46 }

    private class Item(val f: File) {
        private val label: String = run {
            val ms = Ffmpeg.durationMs(f)
            val bits = listOfNotNull(
                if (ms > 0) "%d:%02d".format(ms / 60000, ms / 1000 % 60) else null,
                "%.1f MB".format(f.length() / 1_048_576.0),
                DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT).format(Date(f.lastModified())),
            ).joinToString("  ·  ")
            "<html><b>${LibraryDialog.esc(f.nameWithoutExtension)}</b><br><span style='color:#9a9aa8'>$bits</span></html>"
        }
        override fun toString() = label
    }

    init {
        val p = JPanel(BorderLayout(8, 8)).apply { border = BorderFactory.createEmptyBorder(12, 12, 12, 12) }
        p.add(JLabel("<html>Saved in <b>${LibraryDialog.esc(Places.mixes.path)}</b>. Double-click a mix to play it.</html>"), BorderLayout.NORTH)
        p.add(JScrollPane(list), BorderLayout.CENTER)
        fun sel() = list.selectedValue?.f
        val buttons = JPanel(FlowLayout(FlowLayout.RIGHT))
        buttons.add(JButton("Play").apply { addActionListener { sel()?.let(::openFile) } })
        buttons.add(JButton("Show in folder").apply { addActionListener { openFile(Places.mixes) } })
        buttons.add(JButton("Rename…").apply {
            addActionListener {
                val f = sel() ?: return@addActionListener
                val n = JOptionPane.showInputDialog(this@MixesDialog, "New name:", f.nameWithoutExtension) ?: return@addActionListener
                if (!MixFiles.rename(f, n)) app.error("Couldn't rename it")
                refresh()
            }
        })
        buttons.add(JButton("Delete").apply {
            addActionListener {
                val f = sel() ?: return@addActionListener
                if (JOptionPane.showConfirmDialog(this@MixesDialog, "Delete \"${f.nameWithoutExtension}\"? This can't be undone.",
                        "Delete", JOptionPane.OK_CANCEL_OPTION) == JOptionPane.OK_OPTION) { f.delete(); refresh() }
            }
        })
        buttons.add(JButton("Close").apply { addActionListener { dispose() } })
        p.add(buttons, BorderLayout.SOUTH)
        list.addMouseListener(object : java.awt.event.MouseAdapter() {
            override fun mouseClicked(e: java.awt.event.MouseEvent) { if (e.clickCount == 2) sel()?.let(::openFile) }
        })
        contentPane.add(p)
        refresh()
        place(760, 520)
    }

    private fun refresh() {
        model.clear()
        MixFiles.list().forEach { model.addElement(Item(it)) }
    }
}

/** The full guide (the phone's, written for a computer), plus the keyboard shortcuts. */
class HelpDialog(private val app: App) : JDialog(app.frame, "Help & guide", true) {
    init {
        val html = StringBuilder("<html><body style='font-family:sans-serif;font-size:13px;color:#e6e6ec;background:#0e0e11;margin:12px'>")
        fun hex(c: Int) = "#%06x".format(c and 0xFFFFFF)
        fun heading(t: String, c: Int) = html.append("<h2 style='color:${hex(c)};margin-top:18px;margin-bottom:6px'>${LibraryDialog.esc(t)}</h2>")
        fun row(chip: String, c: Int, text: String) = html.append(
            "<tr><td valign='top' width='120'><div style='border:2px solid ${hex(c)};padding:4px;text-align:center;font-weight:bold'>" +
                "${LibraryDialog.esc(chip)}</div></td><td style='padding-left:12px'>${LibraryDialog.esc(text)}</td></tr>")

        heading("Try it hands-on", Guide.green)
        html.append("<p>Click <b>Start the Nelly tutorial</b> below (or ☰ → Learn to mix) for a guided mix of Nelly's " +
            "\"Air Force Ones\" into \"Grillz\". It loads both songs, lights up each control you need, and moves on when you've done each step.</p>")
        heading("Keyboard shortcuts", Guide.yellow)
        html.append("<table cellpadding='4'>")
        for ((k, v) in shortcuts) row(k, Guide.yellow, v)
        html.append("</table><p>Mouse: drag knobs and faders up/down, or use the scroll wheel over them. Double-click a knob or fader to reset it.</p>")
        heading("Your first mix in 8 steps", Guide.green)
        html.append("<ol>")
        Guide.firstMix(computer = true).filter { !it.startsWith("Tip") }.forEach { html.append("<li style='margin-bottom:4px'>${LibraryDialog.esc(it)}</li>") }
        html.append("</ol>")
        for (s in Guide.sections(computer = true)) {
            heading(s.title, s.color)
            html.append("<table cellpadding='4'>")
            for (it in s.items) row(it.chip, it.color, it.text)
            html.append("</table>")
        }
        html.append("<p style='color:#77778a'>${LibraryDialog.esc(Menus.guideFooter(Version.name))}</p></body></html>")

        val pane = JEditorPane("text/html", html.toString()).apply { isEditable = false; caretPosition = 0 }
        val buttons = JPanel(FlowLayout(FlowLayout.RIGHT))
        buttons.add(JButton("▶ Start the Nelly tutorial").apply { addActionListener { dispose(); app.startTutorial() } })
        buttons.add(JButton("Show labels").apply { addActionListener { dispose(); app.console.helpMode = true } })
        buttons.add(JButton("Close").apply { addActionListener { dispose() } })
        contentPane.add(JScrollPane(pane), BorderLayout.CENTER)
        contentPane.add(buttons, BorderLayout.SOUTH)
        place(900, 720)
        SwingUtilities.invokeLater { pane.caretPosition = 0 }
    }

    companion object {
        val shortcuts = listOf(
            "A  B" to "Pick a song for deck A / deck B",
            "Q  W  E" to "Deck A: CUE (hold to preview), Play/Pause, SYNC",
            "1  2  3  4" to "Deck A hot cues",
            "R  T" to "Deck A: 4-beat loop on/off, effect on/off",
            "O  P  I" to "Deck B: CUE, Play/Pause, SYNC",
            "7  8  9  0" to "Deck B hot cues",
            "U  Y" to "Deck B: 4-beat loop on/off, effect on/off",
            "← →  ↓" to "Crossfader left / right, ↓ = centre",
            "Z X C V" to "Sampler: horn, siren, laser, drop (press again to stop)",
            "N" to "Suggest the next song (what fits after the playing one)",
            "M" to "MIX: blend into the waiting song (press again to take over)",
            "Ctrl+R (⌘R)" to "Start / stop recording",
            "F1" to "This guide",
            "H" to "Show / hide the button labels",
            "Esc" to "Close the labels, or else the tutorial",
        )
    }
}
