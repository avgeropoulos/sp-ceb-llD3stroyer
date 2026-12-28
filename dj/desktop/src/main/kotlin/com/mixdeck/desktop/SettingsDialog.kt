package com.mixdeck.desktop

import com.mixdeck.engine.AutoMix
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.XfadeCurve
import com.mixdeck.ui.Menus.Settings
import java.awt.BorderLayout
import java.awt.Color
import java.awt.Component
import java.awt.Container
import java.awt.Dimension
import java.awt.FlowLayout
import java.awt.Font
import java.awt.GridLayout
import java.awt.Rectangle
import java.awt.event.FocusAdapter
import java.awt.event.FocusEvent
import javax.swing.AbstractButton
import javax.swing.BorderFactory
import javax.swing.Box
import javax.swing.BoxLayout
import javax.swing.ButtonGroup
import javax.swing.JButton
import javax.swing.JCheckBox
import javax.swing.JComponent
import javax.swing.JDialog
import javax.swing.JLabel
import javax.swing.JPanel
import javax.swing.JRadioButton
import javax.swing.JScrollPane
import javax.swing.JSlider
import javax.swing.JToggleButton
import javax.swing.KeyStroke

/** ☰ → Settings…: the [SettingsPanel] in a window. */
class SettingsDialog(app: App) : JDialog(app.frame, Settings.TITLE, true) {
    init {
        val panel = SettingsPanel(app.mixer, saved = { app.settingsChanged() }, checkUpdates = { app.updater.check(manual = true) },
            openMixes = { openFile(Places.mixes) }, done = { dispose() }, getReady = app.getReady) { app.getReady = it; app.settingsChanged() }
        contentPane.add(panel)
        rootPane.defaultButton = panel.done
        rootPane.registerKeyboardAction({ dispose() }, KeyStroke.getKeyStroke("ESCAPE"), JComponent.WHEN_IN_FOCUSED_WINDOW)
        pack()
        place(maxOf(width, 560) + SCROLL_BAR, maxOf(height, 400))
    }
}

/**
 * Volumes, suggestions, crossfader curve, Quantize, MIX length and style, and split cue in one place. Every change applies
 * at once (under the mixer lock) and is [saved]; Done just closes it.
 */
class SettingsPanel(
    private val mixer: Mixer, private val saved: () -> Unit, checkUpdates: () -> Unit, openMixes: () -> Unit, done: () -> Unit,
    getReady: Boolean, setGetReady: (Boolean) -> Unit,
) : JPanel(BorderLayout()) {
    private val grey = Color(0x9A9AA8)
    val done = JButton(Settings.DONE).apply { addActionListener { done() } }

    /** Changes a setting under the mixer lock, then saves the settings. */
    private fun change(f: Mixer.() -> Unit) {
        synchronized(mixer.lock) { mixer.f() }
        saved()
    }

    init {
        val cols = JPanel(GridLayout(1, 2, 24, 0))
        cols.add(column(Settings.SOUND,
            slider(Settings.MASTER, mixer.master) { v -> change { master = v } },
            slider(Settings.SAMPLER, mixer.sampler.volume) { v -> change { sampler.volume = v } },
            slider(Settings.BASS, mixer.bass.volume) { v -> change { bass.volume = v } },
            *(if (DesktopAudioOut.CAN_HOLD) arrayOf<JComponent>(
                JCheckBox(wrapped(Settings.QUICK_KEYS), mixer.quickKeys).apply { addActionListener { val on = isSelected; change { quickKeys = on } } },
                indent(small(wrapped(Settings.QUICK_KEYS_NOTE)))) else emptyArray()),
            gap(), heading(Settings.SUGGESTIONS),
            JCheckBox(wrapped(Settings.GET_READY), getReady).apply { addActionListener { setGetReady(isSelected) } },
            indent(small(wrapped(Settings.getReadyNote(computer = true)))),
        ))
        cols.add(column(Settings.MIXING, *mixing().toTypedArray()))
        keepInSight(cols)

        val footer = JPanel().apply { layout = BoxLayout(this, BoxLayout.Y_AXIS) }
        footer.add(row(JLabel("MixDeck ${Version.name}").bold(), JButton(Settings.CHECK).apply { addActionListener { checkUpdates() } }))
        footer.add(row(small(Settings.songsFolder(Places.data.path))))
        footer.add(row(small(Settings.mixesFolder(Places.mixes.path)), JButton(Settings.OPEN_MIXES).apply { addActionListener { openMixes() } }))
        footer.add(row(small(Settings.PERSONAL_USE)))

        val bottom = JPanel(BorderLayout()).apply {
            border = BorderFactory.createCompoundBorder(BorderFactory.createMatteBorder(1, 0, 0, 0, Color(0x3A3A44)),
                BorderFactory.createEmptyBorder(8, 0, 0, 0))
            add(footer, BorderLayout.CENTER)
            add(JPanel(FlowLayout(FlowLayout.RIGHT, 0, 0)).apply { add(this@SettingsPanel.done) }, BorderLayout.SOUTH)
        }
        border = BorderFactory.createEmptyBorder(16, 18, 12, 18)
        // On a low screen the window is lower than all this: then it scrolls, and Done stays in sight.
        add(JScrollPane(cols, JScrollPane.VERTICAL_SCROLLBAR_AS_NEEDED, JScrollPane.HORIZONTAL_SCROLLBAR_NEVER)
            .apply { border = null; verticalScrollBar.unitIncrement = 16 }, BorderLayout.CENTER)
        add(JPanel(BorderLayout()).apply { border = BorderFactory.createEmptyBorder(12, 0, 0, 0); add(bottom) }, BorderLayout.SOUTH)
    }

    private fun mixing(): List<JComponent> {
        val smooth = JRadioButton(Settings.SMOOTH, mixer.curve == XfadeCurve.SMOOTH)
        val sharp = JRadioButton(Settings.SHARP, mixer.curve == XfadeCurve.SCRATCH)
        ButtonGroup().apply { add(smooth); add(sharp) }
        smooth.addActionListener { change { curve = XfadeCurve.SMOOTH } }
        sharp.addActionListener { change { curve = XfadeCurve.SCRATCH } }

        val quantize = JCheckBox(wrapped(Settings.QUANTIZE), mixer.quantize).apply {
            addActionListener { val on = isSelected; change { quantize = on } }
        }

        val caption = small(Settings.mixCaption(mixer.autoMix.bars, mixer.autoMix.style))
            .roomFor(AutoMix.LENGTHS.flatMap { bars -> AutoMix.STYLES.map { Settings.mixCaption(bars, it) } })
        val group = ButtonGroup()
        val lengths = JPanel(FlowLayout(FlowLayout.LEFT, 6, 0))
        for (bars in AutoMix.LENGTHS) {
            val b = JToggleButton(Settings.barsLabel(bars), mixer.autoMix.bars == bars)
            group.add(b)
            b.addActionListener { change { autoMix.bars = bars }; caption.text = Settings.mixCaption(bars, mixer.autoMix.style) }
            lengths.add(b)
        }

        // Smooth / Echo out / Filter / Quick, two by two so they fit the column.
        val styleCaption = small(wrapped(Settings.styleCaption(mixer.autoMix.style))).roomFor(AutoMix.STYLES.map { wrapped(Settings.styleCaption(it)) })
        val styleGroup = ButtonGroup()
        val styles = JPanel(GridLayout(2, 2, 6, 6)).apply { border = BorderFactory.createEmptyBorder(0, 6, 4, 0) }
        for (style in AutoMix.STYLES) {
            val b = JToggleButton(Settings.styleLabel(style), mixer.autoMix.style == style)
            styleGroup.add(b)
            b.addActionListener {
                change { autoMix.style = style }
                styleCaption.text = wrapped(Settings.styleCaption(style))
                caption.text = Settings.mixCaption(mixer.autoMix.bars, style)
            }
            styles.add(b)
        }
        val styleRow = JPanel(FlowLayout(FlowLayout.LEFT, 0, 0)).apply { add(styles); maximumSize = Dimension(Int.MAX_VALUE, preferredSize.height) }

        val split = JCheckBox(wrapped(Settings.SPLIT_CUE), mixer.splitCue).apply {
            addActionListener { val on = isSelected; change { splitCue = on } }
        }
        return listOf(
            label(Settings.CROSSFADER), indent(smooth), indent(sharp), gap(),
            quantize, gap(),
            label(Settings.MIX_LENGTH), lengths, indent(caption), gap(),
            label(Settings.MIX_STYLE), styleRow, indent(styleCaption), gap(),
            split, indent(small(Settings.SPLIT_CUE_NOTE).apply { text = wrapped(text) }),
        )
    }

    /** On a low screen, Settings scrolls to whatever the Tab key gets to in [c]. */
    private fun keepInSight(c: Container) {
        for (x in c.components) {
            if (x is AbstractButton || x is JSlider) x.addFocusListener(object : FocusAdapter() {
                override fun focusGained(e: FocusEvent) { (x as JComponent).scrollRectToVisible(Rectangle(0, 0, x.width, x.height)) }
            })
            if (x is Container) keepInSight(x)
        }
    }

    private fun slider(title: String, value: Float, set: (Float) -> Unit): JComponent {
        val pct = JLabel(Settings.percent(value))
        val s = JSlider(0, 100, (value * 100).toInt()).apply {
            addChangeListener { pct.text = Settings.percent(this.value / 100f); set(this.value / 100f) }
            // Page Up and Page Down scroll Settings on a low screen, instead of moving a volume by a tenth.
            for (key in listOf("PAGE_UP", "PAGE_DOWN")) getInputMap().put(KeyStroke.getKeyStroke(key), "none")
        }
        return JPanel(BorderLayout(8, 2)).apply {
            add(JLabel(title), BorderLayout.NORTH)
            add(s, BorderLayout.CENTER)
            add(pct.apply { preferredSize = Dimension(44, preferredSize.height) }, BorderLayout.EAST)
            alignmentX = Component.LEFT_ALIGNMENT
            maximumSize = Dimension(Int.MAX_VALUE, preferredSize.height)
            border = BorderFactory.createEmptyBorder(0, 0, 14, 0)
        }
    }

    private fun column(title: String, vararg parts: JComponent) = JPanel().apply {
        layout = BoxLayout(this, BoxLayout.Y_AXIS)
        add(heading(title))
        for (p in parts) { p.alignmentX = Component.LEFT_ALIGNMENT; add(p) }
        add(Box.createVerticalGlue())
    }

    private fun heading(title: String) = JLabel(title).apply { font = font.deriveFont(Font.BOLD, font.size2D + 3f); border = BorderFactory.createEmptyBorder(0, 0, 10, 0) }

    /** Long texts wrap inside their column. */
    private fun wrapped(s: String) = "<html><div style='width:220px'>${LibraryDialog.esc(s)}</div></html>"
    private fun label(s: String) = JLabel(s).bold()
    private fun JLabel.bold() = apply { font = font.deriveFont(Font.BOLD) }
    private fun small(s: String) = JLabel(s).apply { foreground = grey; font = font.deriveFont(font.size2D - 1f) }
    /** Room for the longest of [texts]: nothing moves (or drops off the end) when another one of them is shown. */
    private fun JLabel.roomFor(texts: List<String>) = apply {
        val all = texts.map { small(it).preferredSize }
        preferredSize = Dimension(all.maxOf { it.width }, all.maxOf { it.height }); verticalAlignment = JLabel.TOP
    }
    private fun indent(c: JComponent) = JPanel(FlowLayout(FlowLayout.LEFT, 0, 0)).apply {
        border = BorderFactory.createEmptyBorder(0, 4, 0, 0); add(c)
        maximumSize = Dimension(Int.MAX_VALUE, preferredSize.height)
    }
    private fun gap() = Box.createVerticalStrut(10) as JComponent
    private fun row(vararg c: JComponent) = JPanel(FlowLayout(FlowLayout.LEFT, 8, 2)).apply {
        alignmentX = Component.LEFT_ALIGNMENT
        for (x in c) add(x)
    }
}
