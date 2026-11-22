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
 * Fetches only the start of a YouTube song's audio (about [SECONDS] seconds), for the quick look
 * the Suggested tab takes at songs that aren't on the device.
 *
 * Which stream: YouTube's AAC audio (itag 140, 128 kbps, the same one a full download gets, so a
 * quick look hears what the full analysis will). It's a fragmented MP4: a small header (ftyp,
 * moov), an index (sidx) listing every ~10 s fragment's size and length, then the fragments
 * (moof + mdat). So the first request reads the header and index, and the second asks for just
 * enough whole fragments ([Mp4Index.cut]). The piece is then a complete, shorter fragmented MP4:
 * nothing is cut mid-frame, so FFmpeg and Android's MediaExtractor decode every byte of it. The
 * index is renamed to a "free" box ([Mp4Index.hide]), so no decoder expects the fragments left out.
 *
 * Without an index (another format, or YouTube changes), it takes a byte range sized from the
 * bitrate ([fallbackEnd]); the decoders then stop at the cut-off frame (see the decoders' maxSec).
 *
 * [choose], [Mp4Index] and [fallbackEnd] are pure and tested; [fetch] is the network part.
 */
object QuickPiece {
    /** How much of each song is listened to. */
    const val SECONDS = 80.0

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

    /** What [fetch] got: the bytes it saved and whether it cut on whole fragments. */
    class Fetched(val bytes: Long, val wholeFragments: Boolean, val format: String)

    /**
     * Saves the first ~[seconds] of [videoUrl]'s audio to [dest]. [isCancelled] is checked every
     * 64 KB: once it says yes, it throws [CancellationException] (and [dest] is deleted).
     */
    fun fetch(videoUrl: String, dest: File, seconds: Double = SECONDS, isCancelled: () -> Boolean = { false }): Fetched {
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
        return fetchUrl(stream.content, YouTube.streamHeaders(stream.content), pick, stream.indexEnd, dest, seconds, isCancelled)
    }

    /**
     * Saves the first ~[seconds] of the audio stream at [url] ([pick] says its format and bitrate,
     * [indexEnd] where its index ends if known) to [dest]: the header and index first, then whole
     * fragments up to [Mp4Index.cut]. A server that ignores Range is read only as far as needed.
     */
    fun fetchUrl(
        url: String, headers: Map<String, String>, pick: Option, indexEnd: Int, dest: File,
        seconds: Double = SECONDS, isCancelled: () -> Boolean = { false },
    ): Fetched = try {
        dest.outputStream().buffered(1 shl 16).use { out -> fetchInto(url, pick, indexEnd, headers, seconds, out, isCancelled) }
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
        url: String, pick: Option, indexEnd: Int, headers: Map<String, String>, seconds: Double,
        out: OutputStream, isCancelled: () -> Boolean,
    ): Fetched {
        // The header and index; YouTube says where the index ends, so read at least that far.
        val headLen = maxOf(HEAD_BYTES, (indexEnd + 1).coerceAtMost(512 * 1024))
        val head = readRange(url, headers, 0, headLen.toLong(), isCancelled)
        val sidx = if (pick.format == "m4a") Mp4Index.sidx(head) else null
        val end = sidx?.let { Mp4Index.cut(it, seconds, MAX_BYTES) } ?: fallbackEnd(pick.bitrate, seconds)
        if (sidx != null) Mp4Index.hide(head, sidx.box)
        val first = minOf(head.size.toLong(), end).toInt()
        out.write(head, 0, first)
        var total = first.toLong()
        // A short song can end inside the first read: then the head was the whole file.
        if (head.size >= headLen && end > head.size) {
            total += copyRange(url, headers, head.size.toLong(), end, out, isCancelled)
        }
        if (total == 0L) throw IOException("Got no audio")
        return Fetched(total, sidx != null, pick.format)
    }

    /** Bytes [from] until [until] (exclusive) of [url]. A server that ignores Range is read only that far. */
    private fun readRange(url: String, headers: Map<String, String>, from: Long, until: Long, isCancelled: () -> Boolean): ByteArray {
        val buf = java.io.ByteArrayOutputStream((until - from).toInt())
        copyRange(url, headers, from, until, buf, isCancelled)
        return buf.toByteArray()
    }

    private fun copyRange(url: String, headers: Map<String, String>, from: Long, until: Long, out: OutputStream, isCancelled: () -> Boolean): Long {
        val c = Net.open(url, headers + ("Range" to "bytes=$from-${until - 1}"))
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
            return until - from - left
        } finally { c.disconnect() }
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
    class Sidx(val box: Box, val timescale: Long, val firstOffset: Long, val refs: List<Ref>)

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

    /** Renames [box] in [data] to "free", which every reader skips (the index would promise fragments the piece hasn't got). */
    fun hide(data: ByteArray, box: Box) {
        val at = box.offset.toInt() + 4
        "free".toByteArray(Charsets.ISO_8859_1).copyInto(data, at)
    }

    private fun u32(d: ByteArray, p: Int): Long =
        ((d[p].toLong() and 0xFF) shl 24) or ((d[p + 1].toLong() and 0xFF) shl 16) or ((d[p + 2].toLong() and 0xFF) shl 8) or (d[p + 3].toLong() and 0xFF)

    private fun u64(d: ByteArray, p: Int): Long = (u32(d, p) shl 32) or u32(d, p + 4)
}
