package com.critters.game

import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Day and night, berries, the critter that follows you, and Coral Cove. */
class WorldExtrasTest {
    private fun tap(g: Game, b: Btn) {
        g.pad.key(b, true); repeat(2) { g.update() }
        g.pad.key(b, false); repeat(2) { g.update() }
    }

    private fun step(g: Game, b: Btn) {
        g.pad.key(b, true)
        var n = 0
        val sx = g.px; val sy = g.py
        while (g.px == sx && g.py == sy && n < 40) { g.update(); n++ }
        g.pad.key(b, false)
        while (g.moving && n < 80) { g.update(); n++ }
        repeat(2) { g.update() }
    }

    private fun mash(g: Game, limit: Int = 3000) {
        var n = 0
        while (n < limit && (g.ui.isNotEmpty() || g.scriptRunning)) { tap(g, Btn.A); repeat(4) { g.update() }; n += 8 }
    }

    @Test fun berriesGrowBackEachDay() {
        val clock = Clock.Fixed(12, 100)
        val g = Game(rng = Random(1), clock = clock)
        // The berry tree in Sprout Town is at (18, 7); stand left of it.
        g.debugStart("sprout", 17, 7)
        tap(g, Btn.RIGHT); repeat(10) { g.update() }
        assertTrue(g.berryReady(18, 7))
        tap(g, Btn.A); mash(g)
        assertEquals(1, g.bag.count(Item.BERRY))
        assertFalse(g.berryReady(18, 7))
        tap(g, Btn.A); mash(g)
        assertEquals(1, g.bag.count(Item.BERRY), "only one berry a day")
        clock.d = 101
        assertTrue(g.berryReady(18, 7), "grown back the next day")
        tap(g, Btn.A); mash(g)
        assertEquals(2, g.bag.count(Item.BERRY))
        assertEquals(1, g.flags.count { it.startsWith("berry_") }, "old berry days are forgotten")
        val c = g.party[0]
        c.hp = 1
        assertNotNull(applyItem(Item.BERRY, c))
        assertEquals(minOf(c.maxHp, 21), c.hp)
    }

    @Test fun nightTintsTheWorld() {
        val clock = Clock.Fixed(12)
        val g = Game(rng = Random(2), clock = clock)
        g.debugStart("route1", 9, 20)
        repeat(5) { g.update() }
        g.render()
        val day = g.screen.px.copyOf()
        Shots.screen("day", g.screen)
        clock.h = 22
        assertTrue(g.isNight())
        g.render()
        Shots.screen("night", g.screen)
        val avg = { px: IntArray -> px.sumOf { (it shr 16 and 255) + (it shr 8 and 255) } / px.size }
        assertTrue(avg(g.screen.px) < avg(day) * 3 / 4, "night is darker")
        clock.h = 18
        assertEquals(Game.TimeOfDay.EVENING, g.timeOfDay())
    }

    @Test fun lunaraOnlyAtNight() {
        val clock = Clock.Fixed(12)
        val g = Game(rng = Random(3), clock = clock)
        g.debugStart("cove", 9, 6)
        g.flags += listOf("badge1", "badge2", "badge3", "rival3", "solaris", "champion")
        g.refreshNpcs()
        assertNull(g.npcs.firstOrNull { it.id == "lunara" }, "not by day")
        repeat(60) { g.update() }
        assertTrue(g.plan?.hint?.contains("NIGHT") == true, "the helper says to come back at night")
        clock.h = 23
        g.refreshNpcs()
        assertNotNull(g.npcs.firstOrNull { it.id == "lunara" }, "out at night")
        repeat(10) { g.update() }
        g.render(); Shots.screen("cove_night", g.screen)
    }

    @Test fun critterFollowsAndTalks() {
        val g = Game(rng = Random(4), clock = Clock.Fixed(12))
        g.debugStart("sprout", 9, 7, starter = 5, level = 8)
        assertNotNull(g.follower)
        step(g, Btn.DOWN)
        step(g, Btn.DOWN)
        g.render(); Shots.screen("follower", g.screen)
        // Turn around to face the critter right behind us and talk to it.
        tap(g, Btn.UP); repeat(10) { g.update() }
        assertEquals(Dir.UP, g.face)
        tap(g, Btn.A); repeat(20) { g.update() }
        assertTrue(g.ui.any { it is Dialog }, "the critter answers")
        mash(g)
    }

    @Test fun sailorTakesChampionsToCoralCove() {
        val g = Game(rng = Random(5), clock = Clock.Fixed(12))
        g.debugStart("tide", 16, 12)
        g.flags += listOf("badge1", "badge2", "badge3", "rival3", "solaris", "champion")
        g.refreshNpcs()
        repeat(60) { g.update() }
        assertTrue(g.plan?.pressA == true, "standing by the sailor: ${g.plan?.hint}")
        // Face down at the sailor, say yes.
        tap(g, Btn.DOWN); repeat(10) { g.update() }
        tap(g, Btn.A)
        var n = 0
        while (g.map.id != "cove" && n < 400) { tap(g, Btn.A); repeat(6) { g.update() }; n++ }
        assertEquals("cove", g.map.id)
        for (sp in 23..26) CritterArt.front(sp)
    }
}
