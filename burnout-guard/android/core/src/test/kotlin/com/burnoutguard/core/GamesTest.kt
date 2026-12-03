package com.burnoutguard.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The same examples are in the iOS GamesTests. */
class GamesTest {
    @Test
    fun deckIsSixPairsAndStableForASeed() {
        val a = MatchGame(42)
        assertEquals(12, a.symbols.size)
        assertEquals((0 until 6).associateWith { 2 }, a.symbols.groupingBy { it }.eachCount())
        assertEquals(a.symbols, MatchGame(42).symbols)
        assertEquals("same deck as iOS", listOf(5, 2, 1, 1, 0, 3, 2, 4, 3, 4, 0, 5), a.symbols)
        assertNotEquals(a.symbols, MatchGame(7).symbols)
    }

    @Test
    fun matchRules() {
        val g = MatchGame(42)
        val first = 0
        val partner = g.symbols.indices.first { it != first && g.symbols[it] == g.symbols[first] }
        val other = g.symbols.indices.first { g.symbols[it] != g.symbols[first] }
        assertEquals(MatchGame.FlipResult.FLIPPED, g.flip(first))
        assertEquals(MatchGame.FlipResult.IGNORED, g.flip(first))
        assertEquals(MatchGame.FlipResult.MISMATCH, g.flip(other))
        assertTrue(g.isShowingMismatch)
        assertEquals(MatchGame.FlipResult.IGNORED, g.flip(partner))
        g.hideMismatch()
        assertEquals(MatchGame.Card.FACE_DOWN, g.cards[first])
        assertEquals(MatchGame.FlipResult.FLIPPED, g.flip(first))
        assertEquals(MatchGame.FlipResult.MATCHED, g.flip(partner))
        assertEquals(MatchGame.FlipResult.IGNORED, g.flip(partner))
        assertEquals(2, g.moves)
    }

    @Test
    fun perfectGameTakesSixMoves() {
        val g = MatchGame(3)
        for (pair in 0 until MatchGame.PAIR_COUNT) {
            val idx = g.symbols.indices.filter { g.symbols[it] == pair }
            assertEquals(MatchGame.FlipResult.FLIPPED, g.flip(idx[0]))
            assertEquals(MatchGame.FlipResult.MATCHED, g.flip(idx[1]))
        }
        assertTrue(g.isComplete)
        assertEquals(6, g.moves)
    }

    @Test
    fun breathGarden() {
        val garden = BreathGarden()
        garden.press(0.0)
        assertTrue(garden.isHolding)
        assertFalse("too short", garden.release(1.5))
        assertFalse("no press", garden.release(3.0))
        for (i in 0 until 8) {
            garden.press(i * 10.0)
            garden.release(i * 10.0 + 4)
        }
        assertEquals("stops at the goal", 6, garden.flowers)
        assertTrue(garden.isComplete)
    }

    @Test
    fun bubbleRound() {
        val round = BubbleRound(100.0)
        round.pop(101.0)
        round.pop(159.9)
        round.pop(160.0)
        assertEquals(2, round.popped)
        assertEquals(30.0, round.remaining(130.0), 0.0)
        assertTrue(round.isOver(170.0))
    }
}
