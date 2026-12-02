package com.roccoquest.team

import com.roccoquest.game.SoundSink
import com.roccoquest.game.Storage
import kotlin.test.Test
import kotlin.test.assertTrue

/** Running through a level is a dodge-and-stomp, not a big jumble of bad guys. */
class CrowdTest {
    private val input = TeamInput()
    private val game = TeamGame(input, SoundSink { }, Storage.Memory().apply { save("gift1", 1); save("gift2", 1) })
    private val dt = 1f / 60f

    @Test fun badGuysAreSpreadOutWhenALevelStarts() {
        game.newGame(0, Mon.SPARKY)
        for (i in Levels.all.indices) {
            game.startLevel(i)
            val xs = game.foes.filter { !it.boss }.map { it.x }.sorted()
            val gap = if (i < WORLD_SIZE) TeamGame.CROWD_GAP_W1 else TeamGame.CROWD_GAP
            for ((a, b) in xs.zipWithNext()) assertTrue(b - a >= gap, "level $i: two bad guys only ${b - a} px apart")
            for ((k, x) in xs.withIndex()) {
                val near = xs.subList(k, xs.size).count { it - x < TeamGame.CROWD_WINDOW }
                assertTrue(near <= TeamGame.CROWD_MAX, "level $i: $near bad guys on one screen")
            }
        }
    }

    @Test fun badGuysBumpOffEachOtherInsteadOfPilingUp() {
        game.newGame(0, Mon.SPARKY)
        game.startLevel(0)
        var n = 0
        while (game.state != TeamGame.State.PLAY && n++ < 400) game.update(dt)
        game.foes.clear()
        val r = game.leader
        val ground = r.bottom
        // Two Grumblers walking straight at each other, just ahead of Rocco.
        val a = Grumbler(r.x + 90f, ground, false).apply { vx = 30f }
        val b = Grumbler(r.x + 150f, ground, false).apply { vx = -30f }
        game.foes += a; game.foes += b
        var worst = 0f
        var bounced = false
        repeat(240) {
            game.hurtProof()
            game.update(dt)
            if (!a.dying && !b.dying) worst = maxOf(worst, minOf(a.x + a.w, b.x + b.w) - maxOf(a.x, b.x))
            if (a.vx < 0f && b.vx > 0f) bounced = true
        }
        assertTrue(worst < 6f, "they walked into each other by $worst px")
        assertTrue(bounced, "they bumped and turned round")
    }
}
