package com.mixdeck.desktop

import java.awt.Dimension
import java.awt.GraphicsConfiguration
import java.awt.GraphicsEnvironment
import java.awt.Rectangle
import java.awt.Toolkit
import java.awt.Window

/** The part of a screen that windows can use: not the taskbar, nor a Mac's menu bar and Dock. */
private fun room(screen: GraphicsConfiguration): Rectangle {
    val b = screen.bounds; val i = Toolkit.getDefaultToolkit().getScreenInsets(screen)
    return Rectangle(b.x + i.left, b.y + i.top, b.width - i.left - i.right, b.height - i.top - i.bottom)
}

/** The room there is on the screen this window is on (or opens on). */
internal fun Window.room() = room(graphicsConfiguration)

/** Makes a window this big, or as big as the screen allows, and puts it in the middle of the window it belongs to (or of the screen). */
internal fun Window.place(w: Int, h: Int) {
    val over = owner?.takeIf { it.isShowing }
    val room = (over ?: this).room()
    val at = over?.bounds ?: room
    placeIn(room, Rectangle(at.x + (at.width - w) / 2, at.y + (at.height - h) / 2, w, h))
}

/** As big as MixDeck's window looks good. */
internal const val WIDE = 1600
internal const val HIGH = 820

/** Puts a window back where it was, moved and shrunk if need be. False when no screen is there any more. */
internal fun Window.placeBack(was: Rectangle): Boolean {
    val room = GraphicsEnvironment.getLocalGraphicsEnvironment().screenDevices.map { room(it.defaultConfiguration) }
        .firstOrNull { it.reaches(was) } ?: return false
    placeIn(room, was)
    return true
}

/** The title bar of a window at [w] can be reached here. */
private fun Rectangle.reaches(w: Rectangle) = contains(w.x + w.width / 2, w.y + 16)

/** The place to come back to for a window that fills the screen now: where it [was] before, or the middle of this screen if that was on another one. */
internal fun Window.placeWhenFull(was: Rectangle?): Rectangle = room().let { r ->
    was?.takeIf { r.reaches(it) } ?: fit(r, Rectangle(r.x + (r.width - WIDE) / 2, r.y + (r.height - HIGH) / 2, WIDE, HIGH))
}

private fun Window.placeIn(room: Rectangle, want: Rectangle) {
    fitMinimum(room)
    val least = if (isMinimumSizeSet) minimumSize else Dimension() // (it can have been smaller, on a smaller screen)
    bounds = fit(room, Rectangle(want.x, want.y, maxOf(want.width, least.width), maxOf(want.height, least.height)))
}

/** The least size a window may have is never more than there's [room] for on its screen. */
internal fun Window.fitMinimum(room: Rectangle) {
    if (isMinimumSizeSet) minimumSize = Dimension(minOf(minimumSize.width, room.width), minOf(minimumSize.height, room.height))
}

/** [want], moved and shrunk to fit in [room]. */
private fun fit(room: Rectangle, want: Rectangle): Rectangle {
    val w = minOf(want.width, room.width); val h = minOf(want.height, room.height)
    return Rectangle(want.x.coerceIn(room.x, room.x + room.width - w), want.y.coerceIn(room.y, room.y + room.height - h), w, h)
}
