package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.NextTrack
import com.mixdeck.engine.NowPlaying
import com.mixdeck.engine.Suggestion
import com.mixdeck.engine.TrackProfile
import com.mixdeck.engine.TwistBucket
import com.mixdeck.engine.Twists

/**
 * The YouTube songs on the Suggested tab and where each one is: being looked at, looked at, or not
 * looked at (it failed or was stopped). Songs are looked at in the order they were added (each
 * batch best first, see [interleave]); [rows] ranks the ones looked at against the playing song
 * every time, so the list re-sorts as results arrive. Not thread-safe: the owner locks.
 */
class QuickBoard {
    enum class Kind { LIKE, TWIST }
    enum class Status { CHECKING, DONE, NOT_CHECKED }

    /** A song found for the board: a "like this" song, or a twist from [bucket]'s style. */
    data class Find(val r: YtResult, val bucket: TwistBucket? = null) {
        val kind get() = if (bucket != null) Kind.TWIST else Kind.LIKE
    }

    /** One row: [s] once it's been looked at, [twist] the line saying why it's a twist. */
    data class Row(val r: YtResult, val kind: Kind, val status: Status, val s: Suggestion? = null, val twist: String? = null)

    private class Entry(val find: Find, val order: Int) {
        var status = Status.CHECKING
        var taken = false
        var profile: TrackProfile? = null
    }

    private val entries = LinkedHashMap<String, Entry>()
    private var added = 0
    /** This round's songs (since nothing was waiting) and how many of them are done. */
    var roundTotal = 0; private set
    var roundDone = 0; private set
    /** … and how many of those couldn't be looked at. */
    var roundFailed = 0; private set

    /** Every video id on the board. */
    val ids: Set<String> get() = entries.keys

    val checking: Boolean get() = entries.values.any { it.status == Status.CHECKING }

    /** Twists looked at that didn't mix in well enough (hidden). */
    var misfits = 0; private set

    /** Adds [finds] (ones already on the board are skipped), to be looked at after those waiting. Returns how many were added. */
    fun add(finds: List<Find>): Int {
        if (!checking) { roundTotal = 0; roundDone = 0; roundFailed = 0 }
        var n = 0
        for (f in finds) {
            if (f.r.id in entries) continue
            entries[f.r.id] = Entry(f, added++)
            n++
        }
        roundTotal += n
        return n
    }

    /** Adds a song already looked at (from the cache): it's ranked at once and costs no download. */
    fun addDone(f: Find, p: TrackProfile): Boolean {
        if (f.r.id in entries) return false
        entries[f.r.id] = Entry(f, added++).apply { status = Status.DONE; taken = true; profile = p }
        return true
    }

    /** The next song to look at (marked as taken), or null when none is waiting. */
    fun next(): YtResult? {
        val e = entries.values.firstOrNull { it.status == Status.CHECKING && !it.taken } ?: return null
        e.taken = true
        return e.find.r
    }

    fun done(id: String, p: TrackProfile) {
        val e = entries[id] ?: return
        if (e.status == Status.CHECKING) roundDone++
        e.status = Status.DONE; e.profile = p
    }

    fun failed(id: String) {
        val e = entries[id] ?: return
        if (e.status == Status.CHECKING) { roundDone++; roundFailed++ }
        e.status = Status.NOT_CHECKED
    }

    /** Stop: songs still waiting won't be looked at. Returns how many. */
    fun stopWaiting(): Int {
        var n = 0
        for (e in entries.values) if (e.status == Status.CHECKING && !e.taken) { e.status = Status.NOT_CHECKED; roundDone++; roundFailed++; n++ }
        return n
    }

    /**
     * The rows, best first: songs looked at, ranked against [now] for [direction] (a twist that
     * doesn't mix in by the twist rules is left out); then the songs still being looked at, in the
     * order they're looked at; then the ones that couldn't be. [playingBpm] is the playing song's
     * tempo as it plays now, for the twist line.
     */
    fun rows(now: NowPlaying, direction: Direction, playingBpm: Double): List<Row> {
        val done = ArrayList<Pair<Row, Int>>()
        var bad = 0
        for (e in entries.values) {
            val p = e.profile
            if (e.status != Status.DONE || p == null) continue
            val s = NextTrack.score(now, p, direction)
            val b = e.find.bucket
            if (b != null) {
                if (Twists.misfit(s, now.track) != null) { bad++; continue }
                done += Row(e.find.r, Kind.TWIST, Status.DONE, s, Twists.reason(b, s, playingBpm)) to e.order
            } else done += Row(e.find.r, Kind.LIKE, Status.DONE, s) to e.order
        }
        misfits = bad
        val ranked = done.sortedWith(compareByDescending<Pair<Row, Int>> { it.first.s!!.score }.thenBy { it.second }).map { it.first }
        val waiting = entries.values.filter { it.status == Status.CHECKING }.map { Row(it.find.r, it.find.kind, Status.CHECKING) }
        val failed = entries.values.filter { it.status == Status.NOT_CHECKED }.map { Row(it.find.r, it.find.kind, Status.NOT_CHECKED) }
        return ranked + waiting + failed
    }

    companion object {
        /**
         * One batch in the order it's looked at: the "like this" songs (YouTube's best first) with a
         * twist after every [every] of them, so a few twists come early; twists left over go last.
         */
        fun interleave(like: List<Find>, twists: List<Find>, every: Int = 3): List<Find> {
            val out = ArrayList<Find>(like.size + twists.size)
            var t = 0
            for ((i, f) in like.withIndex()) {
                out += f
                if ((i + 1) % every == 0 && t < twists.size) out += twists[t++]
            }
            while (t < twists.size) out += twists[t++]
            return out
        }
    }
}
