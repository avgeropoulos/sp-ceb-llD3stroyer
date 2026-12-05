package com.roccoquest.team

import com.roccoquest.game.SoundSink
import com.roccoquest.game.Storage
import com.roccoquest.game.TILE
import com.roccoquest.game.VIEW_H
import java.awt.image.BufferedImage
import java.io.File
import javax.imageio.ImageIO
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** Getting back to the file screen, the phone's BACK button, saving on pause, and an easier Rainbow Road. */
class NavTest {
    private val input = TeamInput()
    private val storage = Storage.Memory().apply { save("gift1", 1); save("gift2", 1) }
    private val game = TeamGame(input, SoundSink { }, storage)
    private val dt = 1f / 60f
    private val dir = File("build/screens").apply { mkdirs() }

    private fun run(s: Float) = repeat((s / dt).toInt()) { game.update(dt) }
    private fun tap(x: Float, y: Float) { input.tapX = x; input.tapY = y; input.tap = true; game.update(dt) }
    private fun shot(name: String) {
        val img = BufferedImage((game.viewW * 2).toInt(), (VIEW_H * 2).toInt(), BufferedImage.TYPE_INT_ARGB)
        game.render(AwtGfx(img, 2f))
        ImageIO.write(img, "png", File(dir, "$name.png"))
    }

    @Test fun filesButtonOnTheMapGoesBackToTheFiles() {
        game.newGame(0, Mon.SPARKY)
        game.goToMap(0)
        run(1f)
        assertEquals(TeamGame.State.MAP, game.state)
        for (w in listOf(320f, 427f, 540f)) { game.viewW = w; game.update(dt); shot("nav-map-${w.toInt()}") }
        game.viewW = 427f
        tap(game.viewW - 30f, 12f)
        assertEquals(TeamGame.State.SLOTS, game.state, "FILES opens the file screen")
    }

    @Test fun backButtonsOnTheMenus() {
        game.slotsForTest()
        for (w in listOf(320f, 427f, 540f)) { game.viewW = w; game.update(dt); shot("nav-slots-${w.toInt()}") }
        game.viewW = 427f
        run(0.5f)
        tap(20f, 12f)
        assertEquals(TeamGame.State.PLAYERS, game.state, "BACK from the files")
        run(0.5f)
        shot("nav-players")
        tap(20f, 12f)
        assertEquals(TeamGame.State.TITLE, game.state, "BACK from 1 PLAYER / 2 PLAYERS")
    }

    @Test fun phoneBackButton() {
        // On the title screen the game lets Android handle it.
        assertEquals(TeamGame.State.TITLE, game.state)
        assertFalse(game.onBack())
        // In a level it pauses, and again un-pauses.
        game.newGame(0, Mon.SPARKY)
        run(3.2f)
        assertEquals(TeamGame.State.PLAY, game.state)
        assertTrue(game.onBack()); game.update(dt)
        assertTrue(game.paused)
        assertTrue(game.onBack()); game.update(dt)
        assertFalse(game.paused)
        // On the map it goes back to the files.
        game.goToMap(0)
        run(1f)
        assertTrue(game.onBack()); game.update(dt)
        assertEquals(TeamGame.State.SLOTS, game.state)
        // And from the files to 1 PLAYER / 2 PLAYERS.
        run(0.5f)
        assertTrue(game.onBack()); game.update(dt)
        assertEquals(TeamGame.State.PLAYERS, game.state)
    }

    @Test fun savesWhenTheAppGoesIntoTheBackground() {
        game.newGame(0, Mon.SPARKY)
        run(3.2f)
        game.startLevel(4)
        game.saveOnPause()
        assertEquals(5, storage.load("slot0_level"), "the level being played is saved")
    }

    @Test fun rainbowRoadIsEasier() {
        // World 5's floating rainbow roads (the other rainbow levels have normal ground).
        val rainbow = Levels.all.indices.filter { Levels.all[it].name in setOf("STAR BRIDGE", "RAINBOW ROAD") }
        assertTrue(rainbow.isNotEmpty())
        for (i in rainbow) {
            val rows = Levels.all[i].rows
            // No gap in the road is wider than 2 tiles.
            val road = (0 until rows[0].length).map { x -> rows.any { it[x] == '%' } }
            var gap = 0; var worst = 0
            for (x in road.indices) if (road[x]) gap = 0 else { gap++; worst = maxOf(worst, gap) }
            assertTrue(worst <= 2, "${Levels.all[i].name}: a gap $worst tiles wide")
            assertTrue(rows.sumOf { r -> r.count { it == '|' } } >= 3, "${Levels.all[i].name}: checkpoints")
        }
        // Falling off doesn't cost a heart.
        game.newGame(0, Mon.SPARKY)
        game.startLevel(rainbow.first())
        run(3.2f)
        game.foes.clear()
        val hearts = game.hearts
        game.leader.y = (ROWS + 2) * TILE.toFloat()
        game.update(dt)
        assertEquals(hearts, game.hearts)
    }
}
