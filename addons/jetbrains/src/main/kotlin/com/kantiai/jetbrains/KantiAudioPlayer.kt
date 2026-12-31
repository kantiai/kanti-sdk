package com.kantiai.jetbrains

import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import javax.sound.sampled.AudioFormat
import javax.sound.sampled.AudioSystem
import javax.sound.sampled.DataLine
import javax.sound.sampled.SourceDataLine

class KantiAudioPlayer(private val onError: (Throwable) -> Unit = {}) {
    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "kanti-tiny-audio").apply { isDaemon = true }
    }
    private val epoch = AtomicInteger(0)
    private val activeLine = AtomicReference<SourceDataLine?>(null)

    fun speakAsync(text: String, seed: Int = KantiNative.DEFAULT_SEED) {
        if (text.isBlank()) throw KantiEmptyTextException()
        val myEpoch = epoch.incrementAndGet()
        stopActiveLine()
        speaking = true
        executor.submit {
            if (epoch.get() != myEpoch) return@submit
            try {
                playStreaming(text, seed, myEpoch)
            } catch (e: Throwable) {
                // Pressing Stop closes the line under the writer. That is not a fault.
                if (epoch.get() == myEpoch) onError(e)
            } finally {
                if (epoch.get() == myEpoch) speaking = false
            }
        }
    }

    /** True from the call to speak until the last sample is played. */
    @Volatile
    var speaking: Boolean = false
        private set

    fun stop() {
        speaking = false
        epoch.incrementAndGet()
        stopActiveLine()
    }

    private fun stopActiveLine() {
        val line = activeLine.getAndSet(null)
        if (line != null) {
            try {
                line.stop()
                line.flush()
                line.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun playStreaming(text: String, seed: Int, myEpoch: Int) {
        val format = AudioFormat(
            KantiNative.SAMPLE_RATE.toFloat(),
            16,
            1,
            true,
            false
        )
        val info = DataLine.Info(SourceDataLine::class.java, format)
        val line = AudioSystem.getLine(info) as SourceDataLine
        line.open(format, 4096)
        line.start()
        activeLine.set(line)
        try {
            val bytes = ByteArray(192 * 2)
            KantiNative.stream(text, seed) { pcm ->
                if (epoch.get() != myEpoch) return@stream false
                val len = pcm.size * 2
                val out = if (len <= bytes.size) bytes else ByteArray(len)
                for (i in pcm.indices) {
                    val v = pcm[i].toInt()
                    out[i * 2] = (v and 0xFF).toByte()
                    out[i * 2 + 1] = ((v ushr 8) and 0xFF).toByte()
                }
                line.write(out, 0, len)
                epoch.get() == myEpoch
            }
            if (epoch.get() == myEpoch) {
                line.drain()
            }
        } finally {
            if (activeLine.compareAndSet(line, null)) {
                try {
                    line.stop()
                    line.close()
                } catch (_: Exception) {
                }
            }
        }
    }

    fun dispose() {
        stop()
        executor.shutdownNow()
    }
}
