package com.mixdeck.desktop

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

/** Puts a window back where it was, moved and shrunk if need be. False when no screen is there any more. */
internal fun Window.placeBack(was: Rectangle): Boolean {
    val room = GraphicsEnvironment.getLocalGraphicsEnvironment().screenDevices.map { room(it.defaultConfiguration) }
        .firstOrNull { it.contains(was.x + was.width / 2, was.y + 16) } ?: return false // (its title bar can be reached)
    placeIn(room, was)
    return true
}

private fun Window.placeIn(room: Rectangle, want: Rectangle) {
    val w = minOf(want.width, room.width); val h = minOf(want.height, room.height)
    setBounds(want.x.coerceIn(room.x, room.x + room.width - w), want.y.coerceIn(room.y, room.y + room.height - h), w, h)
}
