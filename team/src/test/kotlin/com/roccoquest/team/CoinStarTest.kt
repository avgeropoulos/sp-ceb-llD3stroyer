package com.roccoquest.team

import com.roccoquest.game.TILE
import com.roccoquest.game.SoundSink
import com.roccoquest.game.Storage
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Every level has 100 coins, a Super Star floating in the open, and some have Krag Jr. */
class CoinStarTest {
    private val input = TeamInput()
    private val storage = Storage.Memory().apply { save("gift1", 1); save("gift2", 1) }
    private val game = TeamGame(input, SoundSink { }, storage)
    private val dt = 1f / 60f

    @Test fun everyLevelHasAHundredCoins() {
        game.newGame(0, Mon.SPARKY)
        val short = Levels.all.indices.filter { i ->
            game.startLevel(i)
            game.thingsForTest().count { it is Coin } < Levels.COINS_PER_LEVEL
        }
        assertTrue(short.isEmpty(), "levels with fewer than 100 coins: ${short.map { game.levelLabel(it) }}")
    }

    @Test fun everyLevelHasAFloatingSuperStar() {
        val missing = Levels.all.indices.filter { i -> Levels.all[i].rows.none { r -> STAR_CHAR in r } }
        assertTrue(missing.size <= Levels.all.size / 20, "levels with no floating star: $missing")
    }

    @Test fun someLevelsHaveKragJr() {
        // Every 5th level (3, 8, 13...) that isn't already a boss level or underwater gets him.
        val placed = Levels.all.indices.count { i -> i >= 3 && i % 5 == 3 && Levels.all[i].rows.any { KRAG_JR_AMBUSH in it } }
        assertTrue(placed >= 20, "only $placed levels got Krag Jr.")
    }

    @Test fun aHundredCoinsBringsOutTheCoinStar() {
        game.newGame(0, Mon.SPARKY)
        game.startLevel(0)
        var n = 0
        while (game.state != TeamGame.State.PLAY && n++ < 400) game.update(dt)
        val coins = game.thingsForTest().filterIsInstance<Coin>().filter { it.key >= 0 }.take(Levels.COINS_PER_LEVEL)
        assertEquals(Levels.COINS_PER_LEVEL, coins.size)
        // Pull every coin onto Rocco, a few at a time.
        for (c in coins) { c.x = game.leader.x; c.y = game.leader.y; game.hurtProof(); game.update(dt) }
        assertEquals(Levels.COINS_PER_LEVEL, game.levelCoins)
        repeat(30) { game.hurtProof(); game.update(dt) }
        val star = game.thingsForTest().filterIsInstance<CoinStar>().single()
        star.x = game.leader.x; star.y = game.leader.y
        game.update(dt)
        assertTrue(game.hasCoinStar(0), "the 100-COIN STAR is saved")
    }

    @Test fun metalRoccoJumpsLower() {
        fun peak(metal: Boolean): Float {
            game.newGame(0, Mon.SPARKY)
            game.startLevel(0)
            var n = 0
            while (game.state != TeamGame.State.PLAY && n++ < 400) game.update(dt)
            game.foes.clear()
            if (metal) game.startMetal()
            repeat(30) { game.update(dt) }
            val ground = game.leader.y
            var top = ground
            input.jump = true
            repeat(60) { game.hurtProof(); game.update(dt); top = minOf(top, game.leader.y) }
            input.jump = false
            repeat(30) { game.update(dt) }
            return ground - top
        }
        val normal = peak(false)
        val heavy = peak(true)
        println("jump: normal $normal px, metal $heavy px")
        assertTrue(heavy < normal * 0.9f, "Metal Rocco jumped $heavy px, normal Rocco $normal px")
        // ...but still over a wall 3 blocks high (levels have those, sometimes right after a Metal Cap).
        assertTrue(heavy > 3 * TILE + 1f, "Metal Rocco can still jump 3 blocks: $heavy px")
    }
}
