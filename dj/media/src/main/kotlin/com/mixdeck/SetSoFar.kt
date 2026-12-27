package com.mixdeck

import com.mixdeck.engine.TrackProfile

/**
 * A song's name in a form that compares fast: artist and title without "(Official Video)", accents
 * or punctuation ([Discovery.key]). Two uploads of a song share it.
 */
data class SongName(val artist: String, val title: String) {
    /** One text for maps and files, "nelly|hot in here". */
    val key get() = "$artist|$title"

    /** The same song, whatever the upload. */
    fun same(o: SongName) = title.isNotEmpty() && title == o.title && (artist.isEmpty() || o.artist.isEmpty() || TwistSearch.sameArtist(artist, o.artist))

    fun sameArtist(o: SongName) = sameArtist(artist, o.artist)

    companion object {
        /**
         * One artist, however the names (as [Discovery.key] writes them) are given: "khaled" and "dj khaled",
         * "kazadzidis" and "stelios kazadzidis", "kool" (what's before an "&") and "kool and the gang".
         * "nelly" and "nelly furtado" are two.
         */
        fun sameArtist(a: String, b: String): Boolean {
            val (short, long) = listOf(a, b).map { it.removePrefix("the ") }.sortedBy { it.length }
            if (short.isEmpty()) return false
            return short == long || long.endsWith(" $short") || long.startsWith("$short and ") || long.startsWith("$short the ") ||
                long.length == short.length && long.split(' ').toSet() == short.split(' ').toSet() // "kazadzidis stelios"
        }

        /** "(Radio Edit)", "2004 Remaster": the same song all the same. A remix is another one. */
        private val EDITION = Regex("""\s*[(\[][^()\[\]]*\b(edit|version|remaster(ed)?|mono|stereo|lp mix|original mix|extended|expanded)\b[^()\[\]]*[)\]]""", RegexOption.IGNORE_CASE)
        private val REMIX = Regex("""remix|bootleg|rework""", RegexOption.IGNORE_CASE)

        fun of(r: YtResult): SongName {
            val id = Discovery.songOf(r)
            val title = EDITION.replace(id.title) { if (REMIX.containsMatchIn(it.value)) it.value else "" }.ifBlank { id.title }
            return SongName(Discovery.key(id.artist.split(ARTISTS).first()), Discovery.key(title))
        }

        fun of(t: Track): SongName = of(YtResult(t.source, t.id.removePrefix("yt_"), t.title, t.artist, t.durationSec.toLong()))

        fun of(p: TrackProfile): SongName = of(YtResult("", p.id.removePrefix("yt_"), p.title, p.artist, p.durationSec.toLong()))

        /** "Nelly & Kelly Rowland", "A x B": the first is whose song it is. */
        private val ARTISTS = Regex("""\s*(?:,|&|\+|/|\s(?:x|X|feat\.?|ft\.?|featuring|with|vs\.?)\s)\s*""")
    }
}

/**
 * The set so far: the few songs played before the one playing now. A song that goes with several of
 * them fits the evening better than one that only goes with the last, and nobody wants the same
 * artist again two songs later.
 */
object SetSoFar {
    /** A pause this long starts a new set. */
    const val PAUSE_MS = 45 * 60_000L

    /** Songs from longer ago don't count. */
    const val SET_MS = 3 * 3600_000L

    /** How much the last, the second last and the third last song before the playing one count. */
    private val WEIGHTS = doubleArrayOf(1.0, 0.7, 0.5)

    /** How many songs before the playing one count. */
    val LENGTH = WEIGHTS.size

    /** Artists played this many songs ago or less are held back. */
    const val ARTISTS_BACK = 5

    /**
     * The songs of this set but [seed] (the one playing), newest first. [history] is newest first
     * too, as [TrackStore.history] keeps it: (song id, when it started).
     */
    fun before(history: List<Pair<String, Long>>, seed: String?, now: Long): List<String> {
        val out = ArrayList<String>()
        var last = now
        for ((id, at) in history) {
            if (last - at > PAUSE_MS || now - at > SET_MS) break
            last = at
            if (id != seed) out += id
        }
        return out
    }

    /**
     * How well a song goes with the songs played before, 0..1. [strengths]: YouTube's strength with
     * each of them, newest first ([Discovery.Found.strength]; 0 = not in its lists, NaN = not asked yet).
     */
    fun fit(strengths: List<Double>): Double {
        var sum = 0.0; var w = 0.0
        for ((i, s) in strengths.take(LENGTH).withIndex()) if (!s.isNaN()) { sum += WEIGHTS[i] * s; w += WEIGHTS[i] }
        return if (w > 0) (sum / w).coerceIn(0.0, 1.0) else 0.0
    }
}
