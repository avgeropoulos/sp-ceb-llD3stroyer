package com.mixdeck.engine

import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.min

/** Shares heavy work over the processor's cores, so listening to a song doesn't keep the DJ waiting. */
internal object Cores {
    /** Threads that help the one that asks: at most three, so the music and the screen keep cores of their own. */
    private val HELPERS = (Runtime.getRuntime().availableProcessors() / 2).coerceIn(1, 3)

    /**
     * Runs [first] here and [others] on their own threads, and waits for all of them. An exception
     * in any of them is thrown here once all have stopped.
     */
    fun together(first: () -> Unit, others: List<() -> Unit>) {
        var failed: Throwable? = null
        val threads = others.map { work ->
            Thread({ try { work() } catch (e: Throwable) { failed = e } }, "MixDeck analysis").apply { isDaemon = true; start() }
        }
        try { first() } finally { threads.forEach { it.join() } }
        failed?.let { throw it }
    }

    /**
     * Does 0 until [n] in pieces of [piece], on a few threads at once. [worker] is called once on
     * each thread, for the buffers it needs, and returns what does one piece ("from" until "to").
     * [progress] is called on this thread; an exception from it stops the work.
     */
    fun split(n: Int, piece: Int, progress: (Float) -> Unit = {}, worker: () -> (Int, Int) -> Unit) {
        val next = AtomicInteger(0)
        fun work(progress: (Float) -> Unit) {
            try {
                val w = worker()
                while (true) {
                    val from = next.getAndAdd(piece)
                    if (from >= n) return
                    progress(from.toFloat() / n)
                    w(from, min(n, from + piece))
                }
            } catch (e: Throwable) {
                next.set(n) // nobody starts another piece
                throw e
            }
        }
        val helpers = min(HELPERS, (n + piece - 1) / piece - 1)
        if (helpers <= 0) work(progress) else together({ work(progress) }, List(helpers) { { work {} } })
    }
}
