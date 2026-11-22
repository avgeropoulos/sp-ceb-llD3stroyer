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

    /** A fragmented MP4 like YouTube's: ftyp, moov, sidx, then [frags] fragments of [fragBytes] bytes and [fragSec] seconds. */
    private fun fmp4(frags: Int, fragBytes: Int = 1000, fragSec: Int = 10, version: Int = 0, firstOffset: Int = 0): ByteArray {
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
        repeat(frags) { i ->
            box("moof", ByteArray(92) { i.toByte() })
            box("mdat", ByteArray(fragBytes - 100 - 8) { i.toByte() })
        }
        return o.toByteArray()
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

    @Test fun fetchesTheHeaderThenWholeFragments() {
        val f = fmp4(30, fragBytes = 40_000)
        Server(f).use { srv ->
            val dest = File(dir, "a.part")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest, seconds = 80.0)
            assertTrue(got.wholeFragments)
            val s = Mp4Index.sidx(f)!!
            val end = Mp4Index.cut(s, 80.0, QuickPiece.MAX_BYTES)
            assertEquals(end, dest.length())
            val saved = dest.readBytes()
            assertEquals("free", String(saved, s.box.offset.toInt() + 4, 4), "the index is hidden")
            assertContentEquals(f.copyOfRange(s.firstOffset.toInt(), end.toInt()), saved.copyOfRange(s.firstOffset.toInt(), end.toInt()))
            assertEquals(listOf("bytes=0-${QuickPiece.HEAD_BYTES - 1}", "bytes=${QuickPiece.HEAD_BYTES}-${end - 1}"), srv.ranges.toList())
        }
    }

    @Test fun aServerIgnoringRangeIsReadOnlyAsFarAsNeeded() {
        val f = fmp4(30, fragBytes = 40_000)
        Server(f, honourRange = false).use { srv ->
            val dest = File(dir, "b.part")
            QuickPiece.fetchUrl(srv.url, emptyMap(), aac, -1, dest, seconds = 30.0)
            val s = Mp4Index.sidx(f)!!
            val end = Mp4Index.cut(s, 30.0, QuickPiece.MAX_BYTES)
            assertEquals(end, dest.length())
            assertContentEquals(f.copyOfRange(QuickPiece.HEAD_BYTES, end.toInt()), dest.readBytes().copyOfRange(QuickPiece.HEAD_BYTES, end.toInt()))
        }
    }

    @Test fun withoutAnIndexItTakesABitrateSizedRange() {
        val body = ByteArray(3_000_000) { (it % 251).toByte() }
        Server(body).use { srv ->
            val dest = File(dir, "c.webm")
            val got = QuickPiece.fetchUrl(srv.url, emptyMap(), QuickPiece.Option(251, "webm", 128_000), -1, dest, seconds = 80.0)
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
