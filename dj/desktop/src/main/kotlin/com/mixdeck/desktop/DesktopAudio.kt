package com.mixdeck.desktop

import com.mixdeck.engine.BlockPcm
import com.mixdeck.engine.Mixer
import com.mixdeck.engine.Pcm
import com.mixdeck.engine.Player
import com.mixdeck.engine.Recordings
import com.mixdeck.engine.WavWriter
import org.bytedeco.ffmpeg.global.avcodec
import org.bytedeco.ffmpeg.global.avformat
import org.bytedeco.ffmpeg.global.avutil
import org.bytedeco.javacv.FFmpegFrameGrabber
import org.bytedeco.javacv.FFmpegFrameRecorder
import org.bytedeco.javacv.FrameGrabber
import java.io.File
import java.io.IOException
import java.nio.ShortBuffer
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.TimeUnit
import javax.sound.sampled.AudioFormat
import javax.sound.sampled.AudioSystem
import javax.sound.sampled.SourceDataLine

/** Plays the mixer through the computer's default audio output. */
class DesktopAudioOut(mixer: Mixer, ahead: Int = 0) {
    private val player = Player(mixer, FRAMES, ahead = maxOf(LEAST, minOf(ahead, FRAMES * 8)), most = FRAMES * 8) { Line(mixer.sampleRate) }

    /** There's no sound output now: what to tell the user, or null. */
    val error: String? get() = player.problem?.let {
        "MixDeck couldn't open your computer's audio output (${it.message}). " +
            "Check that speakers or headphones are connected and not in use by another app. MixDeck keeps trying."
    }

    /** How much sound this computer needs waiting while somebody plays, as found out so far. */
    val ahead get() = player.ahead

    fun start() = player.start()
    fun stop() = player.stop()

    private class Line(sr: Int) : Player.Output {
        private val format = AudioFormat(sr.toFloat(), 16, 2, true, false)
        private val line: SourceDataLine = AudioSystem.getSourceDataLine(format).apply { open(format, FRAMES * 4 * 8); start() }
        private val bytes = ByteArray(FRAMES * 4)
        private var failed = 0
        override var dry = 0; private set
        private var held = false
        /** How much was waiting when it was last looked at: without a write that only gets less. -1: nothing was written yet. */
        private var seen = -1

        override fun hold(ahead: Int) {
            held = ahead > 0 && CAN_HOLD
            if (!held) return
            var left = look()
            var moved = System.nanoTime()
            while (left > ahead) {
                Thread.sleep(1)
                val was = left
                left = look()
                if (left < was) moved = System.nanoTime()
                // Nothing is being played although there's sound.
                else if (System.nanoTime() - moved > STALL_NS) { dry++; return }
            }
        }

        /**
         * How much is waiting. When it ran out (nothing's left, or Windows says that there's suddenly more than there
         * was, or none to write to) that's counted, and the output starts afresh with the next sound: Windows would
         * otherwise take nothing for up to 0.4 s.
         */
        private fun look(): Int {
            val now = waiting()
            // (Some sound cards' position wobbles by a few frames: that's nothing.)
            if (seen < 0 || now > 0 && now <= seen + 64) { if (seen >= 0) seen = minOf(seen, now); return now }
            if (seen > 0) { dry++; line.flush() }
            seen = 0
            return 0
        }

        private fun waiting() = (line.bufferSize - line.available()) / 4

        override fun write(sound: FloatArray): Boolean {
            for (i in sound.indices) {
                val s = (sound[i].coerceIn(-1f, 1f) * 32767f).toInt()
                bytes[i * 2] = s.toByte(); bytes[i * 2 + 1] = (s shr 8).toByte()
            }
            // One block that doesn't get through is a hiccup; an output that's gone takes nothing any more.
            if (held) look()
            failed = if (line.write(bytes, 0, bytes.size) == bytes.size) 0 else failed + 1
            seen = waiting()
            return failed < 2
        }

        override fun close(lost: Boolean) { if (!lost) line.drain(); line.stop(); line.close() }
    }

    companion object {
        private const val FRAMES = 256
        /** Windows mixes in bites of 10 ms and wants the next one early. */
        private val LEAST = FRAMES * if (System.getProperty("os.name").orEmpty().startsWith("Windows")) 5 else 3

        /**
         * Linux sound servers take sound in bites whose size is settled when the output is opened, and don't tell when
         * they run out between two: with little waiting the music would have holes. There it stays as it is.
         */
        val CAN_HOLD = !System.getProperty("os.name").orEmpty().startsWith("Linux")

        /** Longer than any sound card takes from one bite of sound to the next. */
        private const val STALL_NS = 35_000_000L

        /** 48 kHz if the computer's output supports it, otherwise 44.1 kHz. */
        fun pickSampleRate(): Int = listOf(48000, 44100).firstOrNull { sr ->
            runCatching {
                AudioSystem.isLineSupported(javax.sound.sampled.DataLine.Info(SourceDataLine::class.java,
                    AudioFormat(sr.toFloat(), 16, 2, true, false)))
            }.getOrDefault(false)
        } ?: 48000
    }
}

/**
 * Records the master output to a WAV in the background, like the phone app. The WAV stays in
 * [tempDir] until it's saved, so one left by a crash is found and saved at the next start.
 */
class DesktopRecorder(private val mixer: Mixer, private val tempDir: File) {
    private var writer: WavWriter? = null
    private var file: File? = null
    private var thread: Thread? = null
    private val queue = ArrayBlockingQueue<FloatArray>(4096)
    @Volatile var recording = false; private set
    val seconds get() = writer?.seconds ?: 0.0
    /**
     * Called on the recorder's thread when the WAV can't be written (disk full). Recording has
     * stopped taking audio by then: call [stop] to finish the file and save what was recorded.
     */
    @Volatile var onFailed: ((IOException) -> Unit)? = null

    fun start() {
        if (recording) return
        val f = Recordings.newFile(tempDir)
        val w = WavWriter(f, mixer.sampleRate)
        file = f; writer = w; recording = true
        thread = Thread({
            try {
                while (recording || queue.isNotEmpty()) {
                    val b = queue.poll(100, TimeUnit.MILLISECONDS) ?: continue
                    w.write(b, b.size / 2)
                }
            } catch (e: IOException) {
                // Disk full: stop taking audio (the music plays on); the app saves what was recorded.
                synchronized(mixer.lock) { mixer.tap = null }
                queue.clear()
                onFailed?.invoke(e)
            }
        }, "MixDeck recorder").apply { start() }
        synchronized(mixer.lock) { mixer.tap = { buf, n -> queue.offer(buf.copyOf(n * 2)) } }
    }

    fun stop(): File? {
        if (!recording) return null
        synchronized(mixer.lock) { mixer.tap = null }
        recording = false
        thread?.join(3000)
        // If its last part can't be written (disk full), the file still holds the rest.
        runCatching { writer?.close() }
        val f = file
        writer = null; file = null
        return f
    }
}

/** Audio file decoding and encoding with FFmpeg, so any format plays. */
object Ffmpeg {
    init {
        avutil.av_log_set_level(avutil.AV_LOG_ERROR)
    }

    /**
     * Decodes [file] to 16-bit stereo at its own sample rate. With [maxSec] > 0, only about that
     * much from the start, and a file that's cut off (a quick look's piece) gives what decoded
     * before the cut instead of failing.
     */
    fun decode(file: File, maxSec: Double = 0.0, progress: (Float) -> Unit = {}): Pcm {
        FFmpegFrameGrabber(file).use { g ->
            g.sampleMode = FrameGrabber.SampleMode.SHORT
            g.audioChannels = 2
            startOnMix(g)
            val sr = g.sampleRate.takeIf { it > 0 } ?: throw IOException("Not an audio file")
            val limitUs = if (maxSec > 0) (maxSec * 1e6).toLong() else Long.MAX_VALUE
            val total = g.lengthInTime.takeIf { it > 0 }?.coerceAtMost(limitUs) ?: limitUs.takeIf { maxSec > 0 }
            val limit = if (maxSec > 0) (maxSec * sr).toLong() else Long.MAX_VALUE
            val song = BlockPcm.Builder(sr)
            while (song.frames < limit) {
                val frame = try { g.grabSamples() } catch (e: FrameGrabber.Exception) {
                    if (maxSec > 0 && song.frames > 0) break else throw e // a piece ends mid-frame
                } ?: break
                song.add(frame.samples?.firstOrNull() as? ShortBuffer ?: continue)
                if (total != null) progress((g.timestamp.toFloat() / total).coerceIn(0f, 1f))
            }
            runCatching { g.stop() }
            if (song.frames == 0) throw IOException("Couldn't decode any audio")
            progress(1f)
            return song.build()
        }
    }

    /**
     * Opens [g] on the song itself. Files made for DJs (".stem.mp4") have the drums, the bass and the
     * voice as further soundtracks, and left alone FFmpeg may play one of those.
     */
    private fun startOnMix(g: FFmpegFrameGrabber) {
        g.start()
        val f = g.formatContext ?: return
        val sound = (0 until f.nb_streams()).filter { f.streams(it).codecpar().codec_type() == avutil.AVMEDIA_TYPE_AUDIO }
        val mix = sound.firstOrNull { f.streams(it).disposition() and avformat.AV_DISPOSITION_DEFAULT != 0 } ?: sound.firstOrNull() ?: return
        if (mix != g.audioStream) { g.stop(); g.audioStream = mix; g.start() }
    }

    /** Encodes a recorded WAV to AAC in an .m4a file (about 1.4 MB a minute). */
    fun wavToM4a(wav: File, out: File, progress: (Float) -> Unit) {
        FFmpegFrameGrabber(wav).use { g ->
            g.start()
            val total = g.lengthInTime.coerceAtLeast(1)
            FFmpegFrameRecorder(out, 2).use { r ->
                r.format = "mp4"
                r.audioCodec = avcodec.AV_CODEC_ID_AAC
                r.audioBitrate = 192_000
                r.sampleRate = g.sampleRate
                r.audioChannels = 2
                r.start()
                while (true) {
                    val f = g.grabSamples() ?: break
                    r.record(f)
                    progress((g.timestamp.toFloat() / total).coerceIn(0f, 1f))
                }
                r.stop()
            }
            g.stop()
        }
    }

    /** Duration in milliseconds, or 0. */
    fun durationMs(file: File): Long = runCatching {
        FFmpegFrameGrabber(file).use { g -> g.start(); val d = g.lengthInTime / 1000; g.stop(); d }
    }.getOrDefault(0L)
}
