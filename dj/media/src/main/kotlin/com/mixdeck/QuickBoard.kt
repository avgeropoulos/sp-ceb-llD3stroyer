package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.NextTrack
import com.mixdeck.engine.NowPlaying
import com.mixdeck.engine.Suggestion
import com.mixdeck.engine.TrackProfile
import com.mixdeck.engine.TwistBucket
import com.mixdeck.engine.Twists

/**
 * The YouTube songs on the Suggested tab and where each one is: being looked at, looked at, or not
 * looked at (it failed or was stopped). Songs are looked at in the order they were added (each
 * batch best first) with a twist now and then, see [next]; [rows] ranks all of them with [NextRank]
 * every time, so the list re-sorts as results arrive. Not thread-safe: the owner locks.
 */
class QuickBoard {
    enum class Kind { LIKE, TWIST }
    enum class Status { CHECKING, DONE, NOT_CHECKED }

    /** A song found for the board: a "like this" song with what speaks for it ([found]), or a twist from [bucket]'s style. */
    data class Find(val r: YtResult, val bucket: TwistBucket? = null, val found: Discovery.Found? = null) {
        val kind get() = if (bucket != null) Kind.TWIST else Kind.LIKE

        /** Its name and artist, as the user's taste knows them. */
        val traits: Taste.Traits by lazy(LazyThreadSafetyMode.PUBLICATION) { Taste.Traits.of(r, found?.year ?: 0, bucket?.id) }
    }

    /** One row: its place ([rated], also before it's been looked at), [s] once it has, [twist] the line saying why it's a twist. */
    data class Row(val r: YtResult, val kind: Kind, val status: Status, val rated: NextRank.Rated, val s: Suggestion? = null, val twist: String? = null)

    private class Entry(val find: Find) {
        var status = Status.CHECKING
        var taken = false
        var profile: TrackProfile? = null
    }

    private val entries = LinkedHashMap<String, Entry>()
    /** Songs looked at since the last twist. */
    private var sinceTwist = 0
    /** This round's songs (since nothing was waiting) and how many of them are done. */
    var roundTotal = 0; private set
    var roundDone = 0; private set
    /** … and how many of those couldn't be looked at. */
    var roundFailed = 0; private set

    /** Every video id on the board. */
    val ids: Set<String> get() = entries.keys

    fun find(id: String): Find? = entries[id]?.find

    val checking: Boolean get() = entries.values.any { it.status == Status.CHECKING }

    /** Twists looked at that didn't mix in well enough (hidden). */
    var misfits = 0; private set

    /** Adds [finds] (ones already on the board are skipped), to be looked at after those waiting. Returns how many were added. */
    fun add(finds: List<Find>): Int {
        if (!checking) { roundTotal = 0; roundDone = 0; roundFailed = 0 }
        var n = 0
        for (f in finds) {
            if (f.r.id in entries) continue
            entries[f.r.id] = Entry(f)
            n++
        }
        roundTotal += n
        return n
    }

    /** Adds a song already looked at (from the cache): it's ranked at once and costs no download. */
    fun addDone(f: Find, p: TrackProfile): Boolean {
        if (f.r.id in entries) return false
        entries[f.r.id] = Entry(f).apply { status = Status.DONE; taken = true; profile = p }
        return true
    }

    /**
     * The next song to look at (marked as taken), or null when none is waiting: in the order they
     * were added, but a waiting twist comes after every [TWIST_EVERY] others, so one shows early.
     */
    fun next(): YtResult? {
        val waiting = entries.values.filter { it.status == Status.CHECKING && !it.taken }
        val e = waiting.firstOrNull { sinceTwist >= TWIST_EVERY && it.find.bucket != null } ?: waiting.firstOrNull() ?: return null
        sinceTwist = if (e.find.bucket != null) 0 else sinceTwist + 1
        e.taken = true
        return e.find.r
    }

    /** Twists that mix in with [now], and ones that may: still waiting or being looked at. */
    fun twists(now: NowPlaying, direction: Direction): Int = entries.values.count { e ->
        e.find.bucket != null && (e.status == Status.CHECKING ||
            e.profile?.let { Twists.fits(NextTrack.score(now, it, direction), now.track, now.keyLock) } == true)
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
     * The rows, best first: how each song mixes with [now] (once it's been looked at) and what else
     * speaks for it ([evidence]) as one score. A song nobody has listened to yet waits where the rest
     * of what's known puts it. A twist that doesn't mix in by the twist rules is left out, and so are
     * songs [hidden] names. [playingBpm] is the playing song's tempo as it plays now, for the twist
     * line; [after] its short title, for the reasons.
     */
    fun rows(
        now: NowPlaying, direction: Direction, playingBpm: Double, after: String = now.track.title,
        hidden: (Find) -> Boolean = { false }, evidence: (Find, Suggestion?, String?) -> NextRank.Evidence = ::plain,
    ): List<Row> {
        val rows = ArrayList<Pair<Row, String>>(entries.size)
        var bad = 0
        for (e in entries.values) {
            val f = e.find
            if (hidden(f)) continue
            val s = e.profile?.takeIf { e.status == Status.DONE }?.let { NextTrack.score(now, it, direction) }
            if (f.bucket != null && s != null && Twists.misfit(s, now.track, now.keyLock) != null) { bad++; continue }
            val twist = f.bucket?.let { if (s != null) Twists.reason(it, s, playingBpm, Twists.keysSure(now.track, s.track)) else "Twist: ${it.name}" }
            val rated = NextRank.rate(s, evidence(f, s, twist), after, direction)
            rows += Row(f.r, f.kind, e.status, rated, s, twist) to f.traits.name.artist
        }
        misfits = bad
        return NextRank.order(rows, { it.first.rated }, { it.second }, { it.first.kind == Kind.TWIST }).map { it.first }
    }

    companion object {
        /** Only what YouTube said about the song. */
        fun plain(f: Find, s: Suggestion?, twist: String?): NextRank.Evidence =
            NextRank.Evidence(together = f.found?.strength ?: Double.NaN, sources = f.found?.sources ?: 0,
                similarArtist = f.found?.similarArtist ?: false, year = f.found?.year ?: 0, twist = twist)

        const val TWIST_EVERY = 3
    }
}
