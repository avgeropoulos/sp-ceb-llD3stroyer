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
import kotlin.test.assertTrue

/** Mega Pokemon crowns that spit, and the Blue Cap that lets Rocco slip through walls. */
class CrownCapTest {
    private val input = TeamInput()
    private val game = TeamGame(input, SoundSink { }, Storage.Memory().apply { save("gift1", 1); save("gift2", 1) })
    private val dt = 1f / 60f
    private val dir = File("build/screens").apply { mkdirs() }

    private fun startPlaying(level: Int) {
        game.newGame(0, Mon.SPARKY)
        game.startLevel(level)
        var n = 0
        while (game.state != TeamGame.State.PLAY && n++ < 400) game.update(dt)
        game.foes.clear()
    }

    private fun shot(name: String) {
        val img = BufferedImage((game.viewW * 3).toInt(), (VIEW_H * 3).toInt(), BufferedImage.TYPE_INT_ARGB)
        game.render(AwtGfx(img, 3f))
        ImageIO.write(img, "png", File(dir, "$name.png"))
    }

    @Test fun megaPokemonSpitFromTheirCrowns() {
        for ((m, kind) in listOf(Mon.MEGA_BLAZE to CrownKind.FIRE, Mon.MEGA_HYDRO to CrownKind.WATER, Mon.MEGA_BLOOM to CrownKind.LEAF)) {
            startPlaying(0)
            game.monForTest(m)
            game.switchTo(Who.MON)
            repeat(40) { game.update(dt) }
            input.action = true; game.update(dt); input.action = false
            repeat(3) { game.update(dt) }
            val spit = game.thingsForTest().filterIsInstance<CrownSpit>()
            assertEquals(listOf(kind), spit.map { it.kind }.distinct(), "$m spits ${kind.name}")
            shot("crown-${kind.name.lowercase()}")
        }
        // Everyone else has no crown.
        assertEquals(null, CrownKind.of(Mon.BLAZE))
    }

    @Test fun blueCapSlipsThroughTheSecretRoomWall() {
        val i = Levels.all.indices.first { i -> Levels.all[i].rows.any { BLUE_CAP_CHAR in it } }
        val d = Levels.all[i]
        val capY = d.rows.indexOfFirst { BLUE_CAP_CHAR in it }
        val capX = d.rows[capY].indexOf(BLUE_CAP_CHAR)
        startPlaying(i)
        val r = game.rocco
        // Walk Rocco up to the cap: he puts it on.
        r.x = capX * TILE.toFloat() - 20f; r.y = (capY + 2) * TILE - r.h - 0.5f; r.vy = 0f
        input.right = true
        var coins = 0
        repeat(240) {
            game.hurtProof(); game.update(dt)
            coins = game.levelCoins
        }
        input.right = false
        assertTrue(game.ghost, "the Blue Cap is on")
        shot("blue-cap")
        // He went through the wall, into the room (where the secret coins are), and out the other side.
        assertTrue(r.x > (capX + 11) * TILE, "Rocco slipped through: at tile ${r.x / TILE}, room starts at ${capX + 4}")
        val inside = (capX + 5..capX + 9).count { x -> d.rows[capY][x] == 'c' }
        assertEquals(5, inside, "coins in the secret room")
        assertTrue(game.thingsForTest().none { it is Coin && it.cx.toInt() / TILE in capX + 5..capX + 9 && it.y.toInt() / TILE == capY + 1 },
            "he grabbed the secret coins on his way through")
        // Bad guys can't hurt him.
        val hearts = game.hearts
        game.hurt(null)
        assertEquals(hearts, game.hearts)
    }

    @Test fun someLevelsHaveASecretRoom() {
        val n = Levels.all.count { d -> d.rows.any { BLUE_CAP_CHAR in it } }
        assertTrue(n >= 40, "only $n levels have a Blue Cap and a secret room")
    }
}
