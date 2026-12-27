package com.mixdeck

import com.sun.net.httpserver.HttpServer
import java.io.ByteArrayOutputStream
import java.io.DataOutputStream
import java.io.File
import java.net.InetSocketAddress
import java.nio.file.Files
import java.util.concurrent.CancellationException
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class QuickPieceTest {
    // ------------------------------------------------------------------ choosing the stream

    @Test fun takesYouTubesAacWhenItsThere() {
        val opts = listOf(QuickPiece.Option(251, "webm", 140_000), QuickPiece.Option(139, "m4a", 48_000), QuickPiece.Option(140, "m4a", 130_000))
        assertEquals(140, QuickPiece.choose(opts)?.itag)
    }

    @Test fun otherwiseAacNearest128kThenOpus() {
        assertEquals(141, QuickPiece.choose(listOf(QuickPiece.Option(139, "m4a", 48_000), QuickPiece.Option(141, "m4a", 150_000),
            QuickPiece.Option(251, "webm", 128_000)))?.itag)
        assertEquals(251, QuickPiece.choose(listOf(QuickPiece.Option(249, "webm", 50_000), QuickPiece.Option(251, "webm", 135_000)))?.itag)
        assertNull(QuickPiece.choose(emptyList()))
    }

    @Test fun withoutAnIndexTheRangeComesFromTheBitrate() {
        assertEquals(QuickPiece.HEAD_BYTES + (16_000 * 80.0 * 1.1).toLong(), QuickPiece.fallbackEnd(128_000, 80.0))
        assertEquals(QuickPiece.fallbackEnd(160_000), QuickPiece.fallbackEnd(0), "unknown bitrate counts as 160 kbps")
        assertEquals(1_000_000L, QuickPiece.fallbackEnd(320_000, 80.0, maxBytes = 1_000_000))
    }

    // ------------------------------------------------------------------ the MP4 index

    /**
     * A fragmented MP4 like YouTube's: ftyp, moov, sidx, then [frags] fragments of [fragBytes] bytes and
     * [fragSec] seconds. Each fragment's moof has its number and its play time ([wide] = 64 bits), and
     * says how long its samples are: all the same (tfhd), or one by one ([each], in the trun). With
     * [based], its data is found from the start of the file instead of from the moof. Its mdat is
     * filled with its own number.
     */
    private fun fmp4(frags: Int, fragBytes: Int = 1000, fragSec: Int = 10, version: Int = 0, firstOffset: Int = 0,
                     wide: Boolean = true, each: Boolean = false, based: Boolean = false): ByteArray {
        val o = ByteArrayOutputStream()
        val d = DataOutputStream(o)
        fun box(type: String, body: ByteArray) { d.writeInt(8 + body.size); d.writeBytes(type); d.write(body) }
        box("ftyp", ByteArray(24))
        box("moov", ByteArray(100))
        val sb = ByteArrayOutputStream(); val s = DataOutputStream(sb)
        s.writeByte(version); s.write(ByteArray(3)); s.writeInt(1); s.writeInt(44100)
        if (version == 0) { s.writeInt(0); s.writeInt(firstOffset) } else { s.writeLong(0); s.writeLong(firstOffset.toLong()) }
        s.writeShort(0); s.writeShort(frags)
        repeat(frags) { s.writeInt(fragBytes); s.writeInt(44100 * fragSec); s.writeInt(0x90000000.toInt()) }
        box("sidx", sb.toByteArray())
        if (firstOffset > 0) box("free", ByteArray(firstOffset - 8))
        fun bytes(write: DataOutputStream.() -> Unit) = ByteArrayOutputStream().also { DataOutputStream(it).write() }.toByteArray()
        fun DataOutputStream.inner(type: String, body: ByteArray) { writeInt(8 + body.size); writeBytes(type); write(body) }
        repeat(frags) { i ->
            val at = o.size().toLong()
            val samples = 10 // each a tenth of the fragment
            val ticks = 44100 * fragSec / samples
            val moof = bytes {
                inner("mfhd", bytes { writeInt(0); writeInt(i + 1) })
                inner("traf", bytes {
                    inner("tfhd", bytes {
                        writeInt((if (based) 0x1 else 0x20000) or (if (each) 0 else 0x8)); writeInt(1)
                        if (based) writeLong(at)
                        if (!each) writeInt(ticks)
                    })
                    val t = 44100L * fragSec * i
                    inner("tfdt", bytes { writeByte(if (wide) 1 else 0); write(ByteArray(3)); if (wide) writeLong(t) else writeInt(t.toInt()) })
                    inner("trun", bytes {
                        writeInt(0x201 or (if (each) 0x100 else 0)); writeInt(samples); writeInt(0)
                        repeat(samples) { if (each) writeInt(ticks); writeInt(9) }
                    })
                })
            }
            box("moof", moof)
            box("mdat", ByteArray(fragBytes - moof.size - 16) { i.toByte() })
        }
        return o.toByteArray()
    }

    /** What a decoder reads from a fragment's header: its number, when it plays (seconds), and where the data is counted from (−1 = from the moof). */
    private data class Moof(val number: Int, val at: Double, val base: Long, val song: Int)

    /** Every fragment of [d] in order; `song` = which fragment of the song it was (what its mdat is filled with). */
    private fun moofs(d: ByteArray): List<Moof> {
        fun i32(p: Int) = java.nio.ByteBuffer.wrap(d).getInt(p)
        fun i64(p: Int) = java.nio.ByteBuffer.wrap(d).getLong(p)
        val boxes = Mp4Index.boxes(d)
        return boxes.withIndex().filter { it.value.type == "moof" }.map { (k, b) ->
            val p = b.offset.toInt()
            fun find(type: String): Int { var q = p; while (String(d, q + 4, 4, Charsets.ISO_8859_1) != type) q++; return q + 8 }
            val tfhd = find("tfhd"); val tfdt = find("tfdt")
            Moof(i32(find("mfhd") + 4), (if (d[tfdt].toInt() == 1) i64(tfdt + 4) else i32(tfdt + 4).toLong()) / 44100.0,
                if (i32(tfhd) and 1 != 0) i64(tfhd + 8) else -1, d[boxes[k + 1].offset.toInt() + 8].toInt())
        }
    }

    @Test fun readsTheIndexAndCutsOnWholeFragments() {
        val f = fmp4(20)
        val sidx = Mp4Index.sidx(f)!!
        assertEquals(44100L, sidx.timescale)
        assertEquals(20, sidx.refs.size)
        val firstMoof = Mp4Index.boxes(f).first { it.type == "moof" }.offset
        assertEquals(firstMoof, sidx.firstOffset)
        val end = Mp4Index.cut(sidx, 80.0, 2_500_000)
        assertEquals(firstMoof + 8 * 1000, end, "8 fragments of 10 s")
        val cutBoxes = Mp4Index.boxes(f.copyOf(end.toInt()))
        assertEquals("mdat", cutBoxes.last().type)
        assertEquals(end, cutBoxes.last().offset + cutBoxes.last().size, "ends exactly on a fragment")
    }

    @Test fun cutStopsAtTheByteLimitButKeepsOneFragment() {
        val s = Mp4Index.sidx(fmp4(20))!!
        assertEquals(s.firstOffset + 3 * 1000, Mp4Index.cut(s, 80.0, s.firstOffset + 3500))
        assertEquals(s.firstOffset + 1000, Mp4Index.cut(s, 80.0, 10), "the first fragment is always taken")
        val short = Mp4Index.sidx(fmp4(5))!!
        assertEquals(short.firstOffset + 5 * 1000, Mp4Index.cut(short, 80.0, 2_500_000), "a short song: all of it")
    }

    @Test fun readsVersion1IndexesAndAGapAfterTheIndex() {
        val f = fmp4(10, version = 1, firstOffset = 16)
        val s = Mp4Index.sidx(f)!!
        assertEquals(Mp4Index.boxes(f).first { it.type == "moof" }.offset, s.firstOffset)
    }

    @Test fun hidingTheIndexLeavesAPlainFragmentedFile() {
        val f = fmp4(4)
        val s = Mp4Index.sidx(f)!!
        Mp4Index.hide(f, s.box)
        assertEquals(listOf("ftyp", "moov", "free", "moof", "mdat", "moof", "mdat", "moof", "mdat", "moof", "mdat"), Mp4Index.boxes(f).map { it.type })
        assertNull(Mp4Index.sidx(f))
    }

    @Test fun noIndexOrJunkGivesNull() {
        assertNull(Mp4Index.sidx(ByteArray(100)))
        assertNull(Mp4Index.sidx("not an mp4 file at all, just text".toByteArray()))
        val f = fmp4(20)
        val sidxEnd = Mp4Index.boxes(f).first { it.type == "sidx" }.let { it.offset + it.size }
        assertNull(Mp4Index.sidx(f.copyOf(sidxEnd.toInt() - 4)), "an index cut off in the first read")
        assertEquals(listOf("ftyp", "moov"), Mp4Index.boxes(f.copyOf(140)).map { it.type }.take(2))
    }

    @Test fun boxesWithA64BitSize() {
        val d = ByteArrayOutputStream().apply {
            DataOutputStream(this).apply { writeInt(1); writeBytes("mdat"); writeLong(24); write(ByteArray(8)); writeInt(8); writeBytes("free") }
        }.toByteArray()
        assertEquals(listOf(Mp4Index.Box("mdat", 0, 24), Mp4Index.Box("free", 24, 8)), Mp4Index.boxes(d))
    }

    // ------------------------------------------------------------------ which fragments, and joining them

    private fun plan(frags: Int, maxBytes: Long = QuickPiece.MAX_BYTES, fragBytes: Int = 160_000) =
        Mp4Index.plan(Mp4Index.sidx(fmp4(frags, fragBytes = fragBytes))!!, 15.0, 55.0, 0.38, maxBytes)

    @Test fun takesTheStartAndTheBody() {
        // A 4-minute song: 20 s from the start, a minute from 1:30.
        assertEquals(Mp4Index.Plan(2, 9..14), plan(24))
        // The body starts where the song is 38% through, whatever its length.
        assertEquals(Mp4Index.Plan(2, 13..18), plan(36))
        assertEquals(Mp4Index.Plan(2, 228..233), plan(600), "a two-hour mix: still 80 seconds")
    }

    @Test fun shortSongsAreTakenWhole() {
        for (n in 1..8) assertEquals(Mp4Index.Plan(n, null), plan(n), "$n fragments")
        // Just longer: the last minute, so what's left out is the middle of the intro.
        assertEquals(Mp4Index.Plan(2, 3..8), plan(9))
        assertEquals(Mp4Index.Plan(2, 3..8), plan(10))
        assertEquals(Mp4Index.Plan(2, 6..11), plan(16))
    }

    @Test fun theByteLimitShortensTheBodyFirst() {
        val s = Mp4Index.sidx(fmp4(24, fragBytes = 160_000))!!
        assertEquals(Mp4Index.Plan(2, 9..11), plan(24, s.firstOffset + 5 * 160_000 + 10))
        assertEquals(Mp4Index.Plan(2, null), plan(24, s.firstOffset + 2 * 160_000 + 10))
        assertEquals(Mp4Index.Plan(1, null), plan(24, 10), "the first fragment is always taken")
    }

    /** What [QuickPiece] would keep of [f] for plan [p], before joining. */
    private fun cutOut(f: ByteArray, p: Mp4Index.Plan): Pair<ByteArray, Int> {
        val s = Mp4Index.sidx(f)!!
        val end = s.offset(p.start).toInt()
        return f.copyOf(end) + f.copyOfRange(s.offset(p.body!!.first).toInt(), s.offset(p.body!!.last + 1).toInt()) to end
    }

    @Test fun theBodyPlaysOnFromTheStartWithoutAGap() {
        for (wide in listOf(true, false)) for (each in listOf(true, false)) {
            val f = fmp4(24, wide = wide, each = each)
            val p = Mp4Index.Plan(2, 9..14)
            val (d, end) = cutOut(f, p)
            assertEquals(listOf(0.0, 10.0, 90.0, 100.0, 110.0, 120.0, 130.0, 140.0), moofs(d).map { it.at }, "before: it jumps to 1:30")
            Mp4Index.join(d, end, Mp4Index.sidx(f)!!.offset(9) - end)
            val m = moofs(d)
            assertEquals(listOf(0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0), m.map { it.at }, "wide=$wide each=$each")
            assertEquals((1..8).toList(), m.map { it.number })
            assertEquals(listOf(0, 1, 9, 10, 11, 12, 13, 14), m.map { it.song })
        }
    }

    @Test fun offsetsFromTheStartOfTheFileMoveAlong() {
        val f = fmp4(24, based = true)
        val (d, end) = cutOut(f, Mp4Index.Plan(2, 9..14))
        Mp4Index.join(d, end, Mp4Index.sidx(f)!!.offset(9) - end)
        val at = Mp4Index.boxes(d).filter { it.type == "moof" }.map { it.offset }
        assertEquals(at, moofs(d).map { it.base }, "every fragment finds its own data")
    }

    @Test fun joiningChangesNothingElse() {
        val f = fmp4(24)
        val (d, end) = cutOut(f, Mp4Index.Plan(2, 9..14))
        val was = d.copyOf()
        Mp4Index.join(d, end, Mp4Index.sidx(f)!!.offset(9) - end)
        val changed = d.indices.filter { d[it] != was[it] }
        assertTrue(changed.all { it >= end })
        assertTrue(changed.size <= 6 * 12, "only the number and the time of six fragments: ${changed.size} bytes")
        // Nothing to join, or junk: left alone, no exception.
        for (x in listOf(f.copyOf(), ByteArray(50), ByteArray(0), was.copyOf(end + 30))) { val y = x.copyOf(); Mp4Index.join(y, y.size, 1000); assertContentEquals(x, y) }
        Mp4Index.join(was.copyOf(end + 60), end, 1000)
    }

    // ------------------------------------------------------------------ fetching a piece (local server)

    private class Server(val body: ByteArray, val honourRange: Boolean = true) : AutoCloseable {
        val ranges = java.util.concurrent.CopyOnWriteArrayList<String>()
        val http: HttpServer = HttpServer.create(InetSocketAddress("127.0.0.1", 0), 0).apply {
            createContext("/a") { ex ->
                val range = ex.requestHeaders.getFirst("Range")
                ranges += range ?: ""
                val m = range?.let { Regex("""bytes=(\d+)-(\d+)""").find(it) }
                if (honourRange && m != null) {
                    val from = m.groupValues[1].toInt()
                    val to = minOf(m.groupValues[2].toInt(), body.size - 1)
                    ex.responseHeaders.add("Content-Range", "bytes $from-$to/${body.size}")
                    ex.sendResponseHeaders(206, (to - from + 1).toLong())
                    ex.responseBody.use { it.write(body, from, to - from + 1) }
                } else {
                    ex.sendResponseHeaders(200, body.size.toLong())
                    ex.responseBody.use { runCatching { it.write(body) } }
                }
            }
            start()
        }
        val url get() = "http://127.0.0.1:${http.address.port}/a"
        override fun close() = http.stop(0)
    }

    private val dir: File = Files.createTempDirectory("quickpiece").toFile()
    private val aac = QuickPiece.Option(140, "m4a", 128_000)

    @Test fun fetchesTheHeaderThenTheStartAndTheBody() {
        val f = fmp4(30, fragBytes = 40_000)
        Server(f).use { srv ->
            val dest = File(dir, "a.part")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            assertTrue(got.wholeFragments)
            assertEquals(10.0, got.bodySec, 0.01)
            val s = Mp4Index.sidx(f)!!
            val saved = dest.readBytes()
            assertEquals(s.offset(8), saved.size.toLong(), "eight fragments of ten seconds")
            assertEquals(got.bytes, saved.size.toLong())
            assertEquals("free", String(saved, s.box.offset.toInt() + 4, 4), "the index is hidden")
            val m = moofs(saved)
            assertEquals(listOf(0, 12, 13, 14, 15, 16, 17, 18), m.map { it.song })
            assertEquals((0..7).map { it * 10.0 }, m.map { it.at })
            // The first read already holds the start.
            assertEquals(listOf("bytes=0-${QuickPiece.HEAD_BYTES - 1}", "bytes=${s.offset(12)}-${s.offset(19) - 1}"), srv.ranges.toList())
        }
    }

    @Test fun aHeadThatReachesPastTheStartIsCutBack() {
        // Small fragments (a low bitrate): the first read already holds the start and more.
        val f = fmp4(60, fragBytes = 3000)
        Server(f).use { srv ->
            val dest = File(dir, "g.part")
            QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            assertEquals(listOf(0, 24, 25, 26, 27, 28, 29, 30), moofs(dest.readBytes()).map { it.song })
            assertEquals(2, srv.ranges.size)
        }
    }

    @Test fun aStartLongerThanTheFirstReadIsFetchedToItsEnd() {
        // YouTube's real sizes: 160 KB a fragment, so the start needs a read of its own.
        val f = fmp4(24, fragBytes = 160_000)
        Server(f).use { srv ->
            val dest = File(dir, "i.part")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            val s = Mp4Index.sidx(f)!!
            assertEquals(listOf("bytes=0-${QuickPiece.HEAD_BYTES - 1}", "bytes=${QuickPiece.HEAD_BYTES}-${s.offset(1) - 1}",
                "bytes=${s.offset(9)}-${s.offset(16) - 1}"), srv.ranges.toList())
            assertEquals(listOf(0, 9, 10, 11, 12, 13, 14, 15), moofs(dest.readBytes()).map { it.song })
            assertTrue(got.bytes < QuickPiece.TYPICAL_BYTES)
        }
    }

    @Test fun aFileThatEndsEarlyKeepsWhatCame() {
        // The index promises 30 fragments but the file stops inside the 14th: the body's whole ones are used.
        val f = fmp4(30, fragBytes = 40_000)
        val s = Mp4Index.sidx(f)!!
        Server(f.copyOf(s.offset(15).toInt() + 500)).use { srv ->
            val dest = File(dir, "h.part")
            QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            assertEquals(listOf(0.0, 10.0, 20.0, 30.0), moofs(dest.readBytes()).take(4).map { it.at })
        }
    }

    @Test fun usesNoMoreDataThanTheOldFirstMinute() {
        val s = Mp4Index.sidx(fmp4(24, fragBytes = 160_000))!!
        val p = Mp4Index.plan(s, QuickPiece.START_SEC, QuickPiece.BODY_SEC, QuickPiece.BODY_AT, QuickPiece.MAX_BYTES)
        val frags = p.start + p.body!!.count()
        assertTrue(s.offset(frags) <= Mp4Index.cut(s, 80.0, QuickPiece.MAX_BYTES), "$frags fragments")
        assertTrue(s.seconds(0, frags) <= QuickPiece.SECONDS + 0.01, "the decoders stop at SECONDS + 10")
    }

    @Test fun aServerIgnoringRangeIsReadOnlyAsFarAsNeeded() {
        val f = fmp4(30, fragBytes = 40_000)
        Server(f, honourRange = false).use { srv ->
            val dest = File(dir, "b.part")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            val s = Mp4Index.sidx(f)!!
            // It would have to send the whole song up to the body, so this takes the start only.
            val end = Mp4Index.cut(s, QuickPiece.SECONDS, QuickPiece.MAX_BYTES)
            assertEquals(end, dest.length())
            assertEquals(0.0, got.bodySec)
            assertContentEquals(f.copyOfRange(QuickPiece.HEAD_BYTES, end.toInt()), dest.readBytes().copyOfRange(QuickPiece.HEAD_BYTES, end.toInt()))
        }
    }

    @Test fun withoutAnIndexItTakesABitrateSizedRange() {
        val body = ByteArray(3_000_000) { (it % 251).toByte() }
        Server(body).use { srv ->
            val dest = File(dir, "c.webm")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), QuickPiece.Option(251, "webm", 128_000), -1, dest)
            assertFalse(got.wholeFragments)
            assertEquals(QuickPiece.fallbackEnd(128_000, 80.0), dest.length())
            assertContentEquals(body.copyOf(dest.length().toInt()), dest.readBytes())
        }
    }

    @Test fun aShortFileFitsInTheFirstRead() {
        val f = fmp4(3, fragBytes = 2000)
        Server(f).use { srv ->
            val dest = File(dir, "d.part")
            QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest)
            assertEquals(f.size.toLong(), dest.length())
            assertEquals(1, srv.ranges.size)
        }
    }

    @Test fun stoppingDeletesThePiece() {
        val f = fmp4(30, fragBytes = 40_000)
        Server(f).use { srv ->
            val dest = File(dir, "e.part")
            var reads = 0
            assertFailsWith<CancellationException> { QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest) { ++reads > 3 } }
            assertFalse(dest.exists())
        }
    }

    @Test fun anErrorDeletesThePiece() {
        val dest = File(dir, "f.part")
        val port = java.net.ServerSocket(0).use { it.localPort }
        runCatching { QuickPiece.fetchUrl("http://127.0.0.1:$port/x", emptyMap(), aac, -1, dest) }
        assertFalse(dest.exists())
    }
}
