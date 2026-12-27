package com.mixdeck

import org.schabi.newpipe.extractor.MediaFormat
import org.schabi.newpipe.extractor.ServiceList
import org.schabi.newpipe.extractor.stream.AudioStream
import org.schabi.newpipe.extractor.stream.AudioTrackType
import org.schabi.newpipe.extractor.stream.DeliveryMethod
import org.schabi.newpipe.extractor.stream.StreamInfo
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.util.concurrent.CancellationException

/**
 * Fetches two parts of a YouTube song's audio, about [SECONDS] seconds together, for the quick look
 * the Suggested tab takes at songs that aren't on the device: a little of the start (how it comes
 * in) and a longer part from its body, where the song is what it is. An intro is often quieter,
 * without drums or in no clear key, so the first minute alone misjudges many songs: measured on 137
 * songs against the analysis of the whole song, the first 80 seconds were 0.35 off in energy (1–10)
 * and 0.89 alike in sound, 10 seconds of the start with 70 from 40% in 0.24 off and 0.95 alike,
 * with the tempo and the key right a little more often. More of the start and less of the body did worse.
 *
 * Which stream: YouTube's AAC audio (itag 140, 128 kbps, the same one a full download gets, so a
 * quick look hears what the full analysis will). It's a fragmented MP4: a small header (ftyp,
 * moov), an index (sidx) listing every ~10 s fragment's size and length, then the fragments
 * (moof + mdat). So the first request reads the header and index, and two more ask for just the
 * whole fragments wanted ([Mp4Index.plan]). The piece is then a complete, shorter fragmented MP4:
 * nothing is cut mid-frame, so FFmpeg and Android's MediaExtractor decode every byte of it. Two
 * things are put right for them:
 *  - The index is renamed to a "free" box ([Mp4Index.hide]), so no decoder expects the fragments left out.
 *  - Each fragment says when it plays. With the middle missing, those times would jump by a minute
 *    or more: FFmpeg and newer Androids follow them (and stop at the time limit, or see a gap to
 *    fill), older Androids ignore them and simply count on. So the body's times are moved up to
 *    follow the start without a gap ([Mp4Index.join]), and every decoder does the same.
 *
 * Without an index (another format, or YouTube changes), or from a server that can't send parts,
 * it takes the start only: a byte range sized from the bitrate ([fallbackEnd]); the decoders then
 * stop at the cut-off frame (see the decoders' maxSec).
 *
 * [choose], [Mp4Index] and [fallbackEnd] are pure and tested; [fetch] is the network part.
 */
object QuickPiece {
    /** At least this much of the start of a song is listened to (YouTube's fragments make it 10 s) … */
    const val START_SEC = 8.0

    /** … and this much of its body (70 s) … */
    const val BODY_SEC = 65.0

    /** … from this far in (0 = the start, 1 = the end). */
    const val BODY_AT = 0.40

    /** What that comes to at most. */
    const val SECONDS = 80.0

    /** What that is in words, for the notes on screen. */
    const val WHAT = "about 80 seconds, from the start and the middle"

    /** Never fetch more than this per song, whatever the index says. */
    const val MAX_BYTES = 2_500_000L

    /** The first request: the header and the index (both are a few KB; the rest is the song). */
    const val HEAD_BYTES = 64 * 1024

    /** Roughly what one song's piece costs, for the note about mobile data (128 kbps × [SECONDS]). */
    const val TYPICAL_BYTES = 1_300_000L

    /** An audio stream as [choose] sees it. [format] is "m4a" or "webm". */
    data class Option(val itag: Int, val format: String, val bitrate: Int)

    /**
     * The stream to take a piece of: YouTube's 128 kbps AAC (itag 140) when it's there, else
     * another AAC stream nearest 128 kbps (low-bitrate HE-AAC would sound duller to the energy
     * and timbre analysis), else WebM/Opus nearest 128 kbps. Null when there's nothing usable.
     */
    fun choose(options: List<Option>): Option? {
        options.firstOrNull { it.itag == 140 }?.let { return it }
        fun nearest(l: List<Option>) = l.minByOrNull { if (it.bitrate > 0) kotlin.math.abs(it.bitrate - 128_000) else Int.MAX_VALUE }
        return nearest(options.filter { it.format == "m4a" }) ?: nearest(options.filter { it.format == "webm" })
    }

    /**
     * Where to stop reading a stream that has no index: [seconds] at [bitrate] bits/s after the
     * header, plus 10% for the container, at most [maxBytes]. An unknown bitrate counts as 160 kbps.
     */
    fun fallbackEnd(bitrate: Int, seconds: Double = SECONDS, maxBytes: Long = MAX_BYTES): Long {
        val bps = if (bitrate > 0) bitrate else 160_000
        return minOf(maxBytes, HEAD_BYTES + (bps / 8.0 * seconds * 1.1).toLong())
    }

    /** What [fetch] got: the bytes it saved, whether they're whole fragments, and where in the piece the song's body begins (seconds; 0 = it's all one part). */
    class Fetched(val bytes: Long, val wholeFragments: Boolean, val format: String, val bodySec: Double = 0.0)

    /**
     * Saves a piece of [videoUrl]'s audio to [dest]. [isCancelled] is checked every 64 KB: once it
     * says yes, it throws [CancellationException] (and [dest] is deleted).
     */
    fun fetch(videoUrl: String, dest: File, isCancelled: () -> Boolean = { false }): Fetched {
        YouTube.init()
        val info = StreamInfo.getInfo(ServiceList.YouTube, videoUrl)
        val streams = info.audioStreams.filter {
            it.isUrl && it.deliveryMethod == DeliveryMethod.PROGRESSIVE_HTTP &&
                (it.audioTrackType == null || it.audioTrackType == AudioTrackType.ORIGINAL)
        }.ifEmpty { info.audioStreams.filter { it.isUrl && it.deliveryMethod == DeliveryMethod.PROGRESSIVE_HTTP } }
        val byOption = streams.mapNotNull { s -> optionOf(s)?.let { it to s } }
        val pick = choose(byOption.map { it.first }) ?: throw IOException("No audio to listen to for this video")
        val stream = byOption.first { it.first == pick }.second
        if (isCancelled()) throw CancellationException("Stopped")
        return fetchUrl(stream.content, YouTube.streamHeaders(stream.content), pick, stream.indexEnd, dest, isCancelled)
    }

    /**
     * Saves a piece of the audio stream at [url] ([pick] says its format and bitrate, [indexEnd]
     * where its index ends if known) to [dest]: the header and index first, then the fragments
     * [Mp4Index.plan] chose. A server that ignores Range is read from the start, only as far as needed.
     */
    fun fetchUrl(
        url: String, headers: Map<String, String>, pick: Option, indexEnd: Int, dest: File,
        isCancelled: () -> Boolean = { false },
    ): Fetched = try {
        dest.outputStream().use { out -> fetchInto(url, pick, indexEnd, headers, out, isCancelled) }
    } catch (e: Throwable) {
        dest.delete()
        throw e
    }

    private fun optionOf(s: AudioStream): Option? {
        val f = when (s.format) { MediaFormat.M4A -> "m4a"; MediaFormat.WEBMA, MediaFormat.WEBMA_OPUS -> "webm"; else -> return null }
        // bitrate is in bits/s; averageBitrate (when that's all there is) in kbit/s.
        return Option(s.itag, f, if (s.bitrate > 0) s.bitrate else maxOf(0, s.averageBitrate) * 1000)
    }

    private fun fetchInto(
        url: String, pick: Option, indexEnd: Int, headers: Map<String, String>, out: OutputStream, isCancelled: () -> Boolean,
    ): Fetched {
        // The header and index; YouTube says where the index ends, so read at least that far.
        val headLen = maxOf(HEAD_BYTES, (indexEnd + 1).coerceAtMost(512 * 1024))
        val buf = java.io.ByteArrayOutputStream(TYPICAL_BYTES.toInt() * 5 / 4)
        val parts = copyRange(url, headers, 0, headLen.toLong(), buf, isCancelled)
        val head = buf.toByteArray()
        val sidx = if (pick.format == "m4a") Mp4Index.sidx(head) else null
        val plan = sidx?.let { if (parts) Mp4Index.plan(it, START_SEC, BODY_SEC, BODY_AT, MAX_BYTES) else null }
        val end = plan?.let { sidx.offset(it.start) } ?: sidx?.let { Mp4Index.cut(it, SECONDS, MAX_BYTES) } ?: fallbackEnd(pick.bitrate, SECONDS)
        if (sidx != null) Mp4Index.hide(head, sidx.box)
        buf.reset()
        buf.write(head, 0, minOf(head.size.toLong(), end).toInt())
        // A short song can end inside the first read: then the head was the whole file.
        if (head.size >= headLen && end > head.size) copyRange(url, headers, head.size.toLong(), end, buf, isCancelled)
        var bodySec = 0.0
        val body = plan?.body
        if (body != null && buf.size().toLong() == end) {
            val from = sidx.offset(body.first)
            copyRange(url, headers, from, sidx.offset(body.last + 1), buf, isCancelled)
            val data = buf.toByteArray()
            Mp4Index.join(data, end.toInt(), removed = from - end)
            bodySec = sidx.seconds(0, plan.start)
            out.write(data)
        } else buf.writeTo(out)
        if (buf.size() == 0) throw IOException("Got no audio")
        return Fetched(buf.size().toLong(), sidx != null, pick.format, bodySec)
    }

    /**
     * Copies bytes [from] until [until] (exclusive) of [url] to [out], or as many as there are. False
     * when the server ignored the range and sent everything (it's read only as far as needed).
     */
    private fun copyRange(url: String, headers: Map<String, String>, from: Long, until: Long, out: OutputStream, isCancelled: () -> Boolean): Boolean {
        val c = Net.open(url, headers + ("Range" to "bytes=$from-${until - 1}"))
        var keep = false
        try {
            val code = c.responseCode
            if (code != 200 && code != 206) throw IOException("Download failed (HTTP $code)")
            var skip = if (code == 200) from else 0L // the whole file came: drop what's before [from]
            var left = until - from
            val b = ByteArray(1 shl 16)
            c.inputStream.use { inp ->
                while (left > 0) {
                    if (isCancelled()) throw CancellationException("Stopped")
                    val r = inp.read(b)
                    if (r < 0) break
                    var off = 0
                    if (skip > 0) { val s = minOf(skip, r.toLong()).toInt(); skip -= s; off = s }
                    val n = minOf((r - off).toLong(), left).toInt()
                    if (n > 0) { out.write(b, off, n); left -= n }
                }
            }
            // Read to its end: the next part comes over the same connection.
            keep = code == 206
            return code == 206
        } finally { if (!keep) c.disconnect() }
    }
}

/**
 * Just enough of the MP4 box format to cut a fragmented MP4 (YouTube's m4a audio) on whole
 * fragments: top-level boxes and the segment index (sidx, ISO/IEC 14496-12 §8.16.3).
 */
object Mp4Index {
    /** A top-level box: its four-letter [type], where it starts and its size in bytes. */
    data class Box(val type: String, val offset: Long, val size: Long)

    /** One fragment from the index: its size in bytes and length in [Sidx.timescale] ticks. */
    data class Ref(val size: Long, val duration: Long)

    /** The index: [firstOffset] is where the first fragment starts in the file. */
    class Sidx(val box: Box, val timescale: Long, val firstOffset: Long, val refs: List<Ref>) {
        /** Where fragment [i] starts in the file; [refs].size = the end of the last one. */
        fun offset(i: Int): Long { var o = firstOffset; for (k in 0 until i) o += refs[k].size; return o }

        /** How long fragments [from] until [to] are together. */
        fun seconds(from: Int, to: Int): Double { var t = 0L; for (k in from until to) t += refs[k].duration; return t.toDouble() / timescale }
    }

    /** What to fetch: the first [start] fragments, then those in [body] (null when they follow on: then all of it is in [start]). */
    data class Plan(val start: Int, val body: IntRange?)

    /** The top-level boxes that start in [data], in order; stops at the first one that makes no sense. */
    fun boxes(data: ByteArray): List<Box> {
        val out = ArrayList<Box>()
        var o = 0L
        while (o + 8 <= data.size) {
            var size = u32(data, o.toInt())
            val type = String(data, o.toInt() + 4, 4, Charsets.ISO_8859_1)
            if (!type.all { it in ' '..'~' }) break
            var header = 8
            if (size == 1L) {
                if (o + 16 > data.size) break
                size = u64(data, o.toInt() + 8); header = 16
            } else if (size == 0L) size = Long.MAX_VALUE - o // runs to the end of the file
            if (size < header) break
            out += Box(type, o, size)
            if (size == Long.MAX_VALUE - o) break
            o += size
        }
        return out
    }

    /** The first top-level sidx that lies wholly in [data], or null. */
    fun sidx(data: ByteArray): Sidx? {
        val box = boxes(data).firstOrNull { it.type == "sidx" } ?: return null
        if (box.offset + box.size > data.size) return null
        return runCatching { parseSidx(data, box) }.getOrNull()
    }

    private fun parseSidx(d: ByteArray, box: Box): Sidx? {
        var p = box.offset.toInt() + 8
        val version = d[p].toInt() and 0xFF
        p += 4 // version + flags
        p += 4 // reference_ID
        val timescale = u32(d, p); p += 4
        val firstOffset: Long
        if (version == 0) { p += 4; firstOffset = u32(d, p); p += 4 } // earliest_presentation_time, first_offset
        else { p += 8; firstOffset = u64(d, p); p += 8 }
        p += 2 // reserved
        val count = ((d[p].toInt() and 0xFF) shl 8) or (d[p + 1].toInt() and 0xFF); p += 2
        if (timescale <= 0 || p + count * 12L > box.offset + box.size) return null
        val refs = ArrayList<Ref>(count)
        repeat(count) {
            val typeSize = u32(d, p)
            if (typeSize and 0x80000000L != 0L) return null // points at another index: not YouTube's simple layout
            refs += Ref(typeSize and 0x7FFFFFFFL, u32(d, p + 4))
            p += 12
        }
        // first_offset counts from the first byte after the sidx box.
        return Sidx(box, timescale, box.offset + box.size + firstOffset, refs)
    }

    /**
     * Where to stop reading (exclusive) so the file ends on a whole fragment and holds at least
     * [seconds] of audio, or every fragment if the song is shorter. Never past [maxBytes], except
     * that the first fragment is always included.
     */
    fun cut(s: Sidx, seconds: Double, maxBytes: Long): Long {
        var end = s.firstOffset
        var ticks = 0L
        for ((i, r) in s.refs.withIndex()) {
            if (i > 0 && end + r.size > maxBytes) break
            end += r.size
            ticks += r.duration
            if (ticks.toDouble() / s.timescale >= seconds) break
        }
        return end
    }

    /**
     * Which whole fragments make a quick listen: at least [startSec] of the start and [bodySec] of
     * the body, from the fragment that plays [bodyAt] (0..1) of the way through, or earlier if the
     * song ends before that's enough. A song hardly longer than that is taken whole. At most
     * [maxBytes] with the header: the body gives way first.
     */
    fun plan(s: Sidx, startSec: Double, bodySec: Double, bodyAt: Double, maxBytes: Long): Plan {
        val n = s.refs.size
        fun fits(end: Int) = end <= 1 || s.offset(end) <= maxBytes
        var start = 1
        while (start < n && s.seconds(0, start) < startSec) start++
        while (!fits(start)) start--
        var from = start
        while (from < n - 1 && s.seconds(0, from + 1) <= bodyAt * s.seconds(0, n)) from++
        // Back from the end while there isn't enough after it.
        while (from > start && s.seconds(from, n) < bodySec) from--
        var to = from
        var bytes = s.offset(start)
        while (to < n && s.seconds(from, to) < bodySec && bytes + s.refs[to].size <= maxBytes) bytes += s.refs[to++].size
        return when {
            to == from -> Plan(start, null)
            from == start -> Plan(to, null)
            else -> Plan(start, from until to)
        }
    }

    /**
     * Joins two parts of a fragmented MP4: in [data] the fragments from byte [at] on once came
     * [removed] bytes later, after others that were left out. Their play times (tfdt) and numbers
     * (mfhd) are changed to run on from the ones before, and offsets counted from the start of the
     * file (tfhd) moved along. Fragments without times are left as they are: readers just count on.
     */
    fun join(data: ByteArray, at: Int, removed: Long) {
        val all = boxes(data).filter { it.type == "moof" }.map { Moof.of(data, it) }
        val before = all.filter { it.offset < at }
        val after = all.filter { it.offset >= at }
        val last = before.lastOrNull() ?: return
        val first = after.firstOrNull() ?: return
        // How far the times jump: from where the start ends to where the body says it plays.
        val gap = if (last.tfdt >= 0 && first.tfdt >= 0 && last.ticks > 0) first.time(data) - (last.time(data) + last.ticks) else 0
        for ((i, m) in after.withIndex()) {
            if (gap > 0 && m.tfdt >= 0) m.setTime(data, m.time(data) - gap)
            if (m.mfhd >= 0) put32(data, m.mfhd, (if (last.mfhd >= 0) u32(data, last.mfhd) else before.size.toLong()) + 1 + i)
            if (m.base >= 0) put64(data, m.base, u64(data, m.base) - removed)
        }
    }

    /** Where a fragment's header (moof) keeps what [join] changes (−1 = it hasn't got it), and how long the fragment is. */
    private class Moof(val offset: Long, val mfhd: Int, val tfdt: Int, val wide: Boolean, val base: Int, val ticks: Long) {
        fun time(d: ByteArray) = if (wide) u64(d, tfdt) else u32(d, tfdt)
        fun setTime(d: ByteArray, t: Long) = if (wide) put64(d, tfdt, t) else put32(d, tfdt, t)

        companion object {
            fun of(d: ByteArray, moof: Box): Moof {
                var mfhd = -1; var tfdt = -1; var wide = false; var base = -1; var each = 0L; var ticks = 0L
                val end = minOf(moof.offset + moof.size, d.size.toLong()).toInt()
                for (b in inside(d, moof.offset.toInt() + 8, end)) {
                    val p = b.offset.toInt() + 8
                    if (b.type == "mfhd" && p + 8 <= end) mfhd = p + 4
                    if (b.type != "traf") continue
                    for (c in inside(d, p, minOf(b.offset + b.size, end.toLong()).toInt())) {
                        val q = c.offset.toInt() + 8 // version (1 byte) and flags (3)
                        if (q + 8 > end) continue
                        val flags = u32(d, q).toInt() and 0xFFFFFF
                        when (c.type) {
                            "tfdt" -> { wide = d[q].toInt() == 1; tfdt = q + 4 }
                            "tfhd" -> {
                                var o = q + 8 // after the track's number
                                if (flags and 0x1 != 0) { base = o; o += 8 }
                                if (flags and 0x2 != 0) o += 4
                                if (flags and 0x8 != 0 && o + 4 <= end) each = u32(d, o)
                            }
                            "trun" -> {
                                val count = u32(d, q + 4).toInt()
                                var o = q + 8
                                if (flags and 0x1 != 0) o += 4
                                if (flags and 0x4 != 0) o += 4
                                val step = 4 * Integer.bitCount(flags and 0xF00)
                                if (flags and 0x100 == 0) ticks += count * each
                                else for (k in 0 until count) { if (o + 4 > end) break; ticks += u32(d, o); o += step }
                            }
                        }
                    }
                }
                return Moof(moof.offset, mfhd, tfdt, wide, base, ticks)
            }

            private fun inside(d: ByteArray, from: Int, to: Int): List<Box> {
                val out = ArrayList<Box>(); var o = from
                while (o + 8 <= to) {
                    val size = u32(d, o)
                    if (size < 8 || o + size > to) break
                    out += Box(String(d, o + 4, 4, Charsets.ISO_8859_1), o.toLong(), size)
                    o += size.toInt()
                }
                return out
            }
        }
    }

    /** Renames [box] in [data] to "free", which every reader skips (the index would promise fragments the piece hasn't got). */
    fun hide(data: ByteArray, box: Box) {
        val at = box.offset.toInt() + 4
        "free".toByteArray(Charsets.ISO_8859_1).copyInto(data, at)
    }

    private fun u32(d: ByteArray, p: Int): Long =
        ((d[p].toLong() and 0xFF) shl 24) or ((d[p + 1].toLong() and 0xFF) shl 16) or ((d[p + 2].toLong() and 0xFF) shl 8) or (d[p + 3].toLong() and 0xFF)

    private fun u64(d: ByteArray, p: Int): Long = (u32(d, p) shl 32) or u32(d, p + 4)

    private fun put32(d: ByteArray, p: Int, v: Long) { for (i in 0..3) d[p + i] = (v shr (24 - 8 * i)).toByte() }
    private fun put64(d: ByteArray, p: Int, v: Long) { put32(d, p, v ushr 32); put32(d, p + 4, v and 0xFFFFFFFFL) }
}
