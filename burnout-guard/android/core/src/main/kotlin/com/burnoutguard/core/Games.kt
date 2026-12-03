package com.burnoutguard.core

import kotlin.math.max

/*
 * Logic for the "Unwind" games (Nurse Burnout Guard). The screens live in the
 * apps; the rules live here so iOS and Android behave the same. The iOS app has
 * the same rules in Games.swift, and both test suites check the same examples.
 */

/** Calm match: 6 pairs on 12 cards. Two face-up cards that don't match turn back over. */
class MatchGame(seed: Long) {
    enum class Card { FACE_DOWN, FACE_UP, MATCHED }
    enum class FlipResult { IGNORED, FLIPPED, MATCHED, MISMATCH }

    /** symbols[i] is the pair id (0 until 6) of card i. The same seed always gives the same deck. */
    val symbols: List<Int>
    private val _cards: MutableList<Card>
    val cards: List<Card> get() = _cards
    var moves = 0
        private set
    private val open = mutableListOf<Int>()

    init {
        val deck = (0 until PAIR_COUNT).flatMap { listOf(it, it) }.toMutableList()
        // 64-bit LCG with unsigned arithmetic, identical to the Swift version.
        var state: ULong = if (seed == 0L) 0x9E3779B97F4A7C15uL else seed.toULong()
        for (i in deck.size - 1 downTo 1) {
            state = state * 6364136223846793005uL + 1442695040888963407uL
            val j = ((state shr 33) % (i + 1).toULong()).toInt()
            val t = deck[i]; deck[i] = deck[j]; deck[j] = t
        }
        symbols = deck
        _cards = MutableList(deck.size) { Card.FACE_DOWN }
    }

    val isComplete: Boolean get() = _cards.all { it == Card.MATCHED }

    /** True while two unmatched cards are showing; taps are ignored until [hideMismatch]. */
    val isShowingMismatch: Boolean get() = open.size == 2

    fun flip(index: Int): FlipResult {
        if (index !in _cards.indices || _cards[index] != Card.FACE_DOWN || open.size >= 2) return FlipResult.IGNORED
        _cards[index] = Card.FACE_UP
        open += index
        if (open.size < 2) return FlipResult.FLIPPED
        moves += 1
        val (a, b) = open
        return if (symbols[a] == symbols[b]) {
            _cards[a] = Card.MATCHED
            _cards[b] = Card.MATCHED
            open.clear()
            FlipResult.MATCHED
        } else {
            FlipResult.MISMATCH
        }
    }

    fun hideMismatch() {
        if (open.size != 2) return
        for (i in open) _cards[i] = Card.FACE_DOWN
        open.clear()
    }

    companion object {
        const val PAIR_COUNT = 6
    }
}

/**
 * Breathing garden: hold to breathe in, let go to breathe out. A hold of at
 * least [MINIMUM_HOLD] seconds, released, is one breath and grows one flower.
 */
class BreathGarden {
    var flowers = 0
        private set
    private var pressedAt: Double? = null

    val isComplete: Boolean get() = flowers >= GOAL
    val isHolding: Boolean get() = pressedAt != null

    fun press(atSeconds: Double) {
        if (!isComplete) pressedAt = atSeconds
    }

    /** Returns true when this release completed a breath. */
    fun release(atSeconds: Double): Boolean {
        val start = pressedAt ?: return false
        pressedAt = null
        if (isComplete || atSeconds - start < MINIMUM_HOLD) return false
        flowers += 1
        return true
    }

    companion object {
        const val GOAL = 6
        const val MINIMUM_HOLD = 2.0
    }
}

/** Bubble pop: a 60-second round. Only the count matters; there is no way to lose. */
class BubbleRound(val startedAt: Double) {
    var popped = 0
        private set

    fun remaining(atSeconds: Double): Double = max(0.0, SECONDS - (atSeconds - startedAt))
    fun isOver(atSeconds: Double): Boolean = remaining(atSeconds) == 0.0

    fun pop(atSeconds: Double) {
        if (!isOver(atSeconds)) popped += 1
    }

    companion object {
        const val SECONDS = 60.0
    }
}
