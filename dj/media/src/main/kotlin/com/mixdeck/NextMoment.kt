package com.mixdeck

import com.mixdeck.engine.Direction
import com.mixdeck.engine.NextRank
import com.mixdeck.engine.Suggestion

/** A song on the device with its place among the suggestions. [mixedBefore]: the user has mixed the playing song into it. */
data class Ranked(val s: Suggestion, val rated: NextRank.Rated, val mixedBefore: Boolean = false) {
    val track get() = s.track
    val stars get() = rated.stars
    val score get() = rated.score
}

/**
 * What's known about this moment of the set, for judging any song as the next one: what YouTube
 * plays with the playing song and with the ones before it, who was played lately, and what this
 * user likes. [evidence] puts it together for [NextRank]. Not thread-safe: the owner locks.
 */
internal class NextMoment(seed: Track, private val taste: Taste?, earlier: List<Track> = emptyList()) {
    /** The playing song. */
    val seed: Taste.Traits = Taste.Traits.of(seed)

    /** Its title as a reason line says it ("Often played after Hot in Herre"). */
    val title: String = short(Discovery.songOf(YtResult(seed.source, seed.id.removePrefix("yt_"), seed.title, seed.artist, 0)).title.ifBlank { seed.title })

    /** What goes with it, once YouTube answered. */
    var with: Index? = null

    /** A song played before it. */
    class Earlier(val track: Track) {
        val name = SongName.of(track)
        /** What goes with it, once that's known. */
        var with: Index? = null
    }

    /** The songs before the playing one, newest first. The first [SetSoFar.LENGTH] of them say what fits the set; all of them, whose artists just had a turn. */
    val earlier: List<Earlier> = earlier.take(SetSoFar.ARTISTS_BACK - 1).map(::Earlier)

    /** A song's companions by name, so any upload of a song is found. */
    class Index(val c: Discovery.Companions) {
        private val byTitle = HashMap<String, MutableList<Pair<SongName, Discovery.Found>>>()
        private val byId = HashMap<String, Discovery.Found>()
        private val artists = ArrayList<String>()

        init {
            for (f in c.songs) {
                val n = SongName.of(f.r)
                byId[f.r.id] = f
                byTitle.getOrPut(n.title) { ArrayList(1) } += n to f
                if (n.artist.isNotEmpty()) artists += n.artist
            }
            artists += c.similarArtists.map(Discovery::key).filter { it.isNotEmpty() }
        }

        private val known = artists.toHashSet()

        fun find(n: SongName): Discovery.Found? = byTitle[n.title]?.firstOrNull { it.first.same(n) }?.second
        fun find(videoId: String): Discovery.Found? = byId[videoId]

        /** The artist has other songs here, or YouTube Music calls them similar. */
        fun hasArtist(artist: String) = artist.isNotEmpty() && (artist in known || known.any { TwistSearch.sameArtist(it, artist) })

        companion object {
            /** Null when YouTube had nothing: that says nothing about any song. */
            fun of(c: Discovery.Companions?): Index? = c?.takeIf { it.songs.isNotEmpty() }?.let(::Index)
        }
    }

    /**
     * What speaks for song [t] now. [found]: what YouTube said about it with the playing song (looked
     * up by name when null). [s]: how it mixes, if somebody has listened to it. [twist]: its own line, for a twist.
     */
    fun evidence(t: Taste.Traits, found: Discovery.Found?, s: Suggestion?, direction: Direction, twist: String? = null): NextRank.Evidence {
        val f = found ?: with?.find(t.name)
        val year = f?.year?.takeIf { it > 0 } ?: t.year
        val ties = earlier.take(SetSoFar.LENGTH).map { e -> e.with?.let { it.find(t.name)?.strength ?: 0.0 } ?: Double.NaN }
        val v = taste?.verdict(t.copy(year = year).mixing(s), direction)
        val mixed = taste?.mixedBefore(seed.name, t.name) ?: 0.0
        return NextRank.Evidence(
            together = f?.strength ?: with?.let { if (it.hasArtist(t.name.artist)) ARTIST_KNOWN else ABSENT } ?: Double.NaN,
            sources = f?.sources ?: 0,
            similarArtist = f?.similarArtist ?: false,
            year = year,
            nowYear = with?.c?.year?.takeIf { it > 0 } ?: seed.year,
            set = SetSoFar.fit(ties),
            setSongs = ties.count { it >= NextRank.SOMETIMES },
            artistAgo = if (seed.name.sameArtist(t.name)) 1 else earlier.indexOfFirst { it.name.sameArtist(t.name) }.let { if (it < 0) 0 else it + 2 },
            taste = v?.value ?: 0.0,
            // "You've mixed these two before" says that it was played, too.
            tasteWhy = v?.why?.takeUnless { it == Taste.PLAYED_IT && mixed >= NextRank.MIXED },
            mixedBefore = mixed,
            twist = twist,
        )
    }

    companion object {
        /**
         * How strongly a song from the device goes with the playing one when YouTube's lists don't have
         * it. They hold some 80 songs of thousands that would do, so that's no verdict: a little when
         * the artist is new to them …
         */
        const val ABSENT = 0.15

        /** … and nearly "goes with" when the lists have other songs by the artist. */
        const val ARTIST_KNOWN = 0.34

        /** A title short enough for a reason line: "Don't Stop Believin'" stays, "Everybody (Backstreet's Back)" loses its end. */
        fun short(title: String, max: Int = 26): String {
            val t = title.trim()
            if (t.length <= max) return t
            val bare = t.substringBefore(" (").trim()
            if (bare.length in 3..max) return bare
            return t.take(max).substringBeforeLast(' ', t.take(max)).trimEnd(' ', ',', '-', '(', '.') + "…"
        }
    }
}
