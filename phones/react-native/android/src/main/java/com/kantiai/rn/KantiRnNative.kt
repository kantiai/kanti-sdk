package com.kantiai.rn

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import android.util.Base64
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

data class KantiRnPlaybackStats(
    val framesWritten: Long,
    val playbackHeadPosition: Int,
    val audioFocusGranted: Boolean,
    val stoppedEarly: Boolean
)

internal object KantiRnNative {
    init {
        System.loadLibrary("kanti_rn_jni")
    }

    fun interface ChunkListener {
        fun onChunk(pcmBytes: ByteArray)
    }

    private class PlaybackSession(
        val track: AudioTrack,
        val audioManager: AudioManager?,
        val focusRequest: Any?,
        val focusListener: AudioManager.OnAudioFocusChangeListener?,
        val audioFocusGranted: Boolean
    ) {
        val cancelled = AtomicBoolean(false)
        val released = AtomicBoolean(false)
        val framesWritten = AtomicLong(0L)
        val stateLock = Any()
    }

    val worker = Executors.newSingleThreadExecutor { r ->
        Thread(r, "kanti-rn-worker").apply { isDaemon = true }
    }

    private val activeSession = AtomicReference<PlaybackSession?>(null)

    @Volatile
    var lastStats: KantiRnPlaybackStats = KantiRnPlaybackStats(0L, 0, false, false)
        private set

    external fun nativeInit()
    external fun nativeSayBytes(text: String, seed: Int, speed: Float): ByteArray?
    external fun nativeStreamBytes(text: String, seed: Int, speed: Float, listener: ChunkListener): Int

    fun sayBase64(text: String, seed: Int, speed: Float): String {
        val bytes = nativeSayBytes(text, seed, speed)
            ?: throw IllegalStateException("Kanti Tiny produced no speech for the input text.")
        return Base64.encodeToString(bytes, Base64.NO_WRAP)
    }

    fun streamBase64(text: String, seed: Int, speed: Float, onChunkBase64: (String) -> Unit): Int {
        val total = nativeStreamBytes(text, seed, speed) { bytes ->
            onChunkBase64(Base64.encodeToString(bytes, Base64.NO_WRAP))
        }
        if (total <= 0) {
            throw IllegalStateException("Kanti Tiny produced no speech for the input text.")
        }
        return total
    }

    fun speakBlocking(text: String, seed: Int, speed: Float, context: Context? = null) {
        stopPlayback()
        val minBuf = AudioTrack.getMinBufferSize(
            24000,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBuf <= 0) {
            throw IllegalStateException("AudioTrack rejected 24 kHz mono 16-bit format (code $minBuf).")
        }
        val bufferSize = maxOf(minBuf * 2, 9600)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(24000)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        val track = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setBufferSizeInBytes(bufferSize)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } else {
            @Suppress("DEPRECATION")
            AudioTrack(
                attrs,
                format,
                bufferSize,
                AudioTrack.MODE_STREAM,
                AudioManager.AUDIO_SESSION_ID_GENERATE
            )
        }
        if (track.state != AudioTrack.STATE_INITIALIZED) {
            track.release()
            throw IllegalStateException("AudioTrack failed to initialize.")
        }

        var audioManager: AudioManager? = null
        var focusRequest: Any? = null
        var focusListener: AudioManager.OnAudioFocusChangeListener? = null
        var focusGranted = false
        if (context != null) {
            audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager != null) {
                val listener = AudioManager.OnAudioFocusChangeListener { change ->
                    if (change == AudioManager.AUDIOFOCUS_LOSS ||
                        change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
                    ) {
                        stopPlayback()
                    }
                }
                focusListener = listener
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                        .setAudioAttributes(attrs)
                        .setOnAudioFocusChangeListener(listener)
                        .build()
                    focusRequest = req
                    focusGranted =
                        audioManager.requestAudioFocus(req) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
                } else {
                    @Suppress("DEPRECATION")
                    val res = audioManager.requestAudioFocus(
                        listener,
                        AudioManager.STREAM_MUSIC,
                        AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                    )
                    focusGranted = res == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
                }
            }
        }

        val session = PlaybackSession(track, audioManager, focusRequest, focusListener, focusGranted)
        activeSession.set(session)
        try {
            track.play()
            val total = nativeStreamBytes(text, seed, speed) { chunkBytes ->
                if (session.cancelled.get() || activeSession.get() !== session) return@nativeStreamBytes
                var offset = 0
                var zeroRetries = 0
                while (offset < chunkBytes.size && !session.cancelled.get() && activeSession.get() === session) {
                    val remaining = chunkBytes.size - offset
                    val n = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        track.write(chunkBytes, offset, remaining, AudioTrack.WRITE_BLOCKING)
                    } else {
                        track.write(chunkBytes, offset, remaining)
                    }
                    if (session.cancelled.get() || activeSession.get() !== session) break
                    if (n < 0) break
                    if (n == 0) {
                        zeroRetries++
                        if (zeroRetries > 200) break
                        try { Thread.sleep(5L) } catch (_: InterruptedException) { Thread.currentThread().interrupt(); break }
                        continue
                    }
                    zeroRetries = 0
                    session.framesWritten.addAndGet((n / 2).toLong())
                    offset += n
                }
            }
            if (total <= 0 && !session.cancelled.get()) {
                throw IllegalStateException("Kanti Tiny produced no speech for the input text.")
            }
            if (!session.cancelled.get()) {
                runCatching { track.stop() }
                val targetFrames = session.framesWritten.get()
                val deadlineNs = System.nanoTime() + 600_000_000L
                while (!session.cancelled.get() && System.nanoTime() < deadlineNs) {
                    val head = runCatching { track.playbackHeadPosition }.getOrDefault(0)
                    if (head >= targetFrames) break
                    try {
                        Thread.sleep(10L)
                    } catch (_: InterruptedException) {
                        Thread.currentThread().interrupt()
                        break
                    }
                }
            }
        } finally {
            val headPos = runCatching { track.playbackHeadPosition }.getOrDefault(0)
            lastStats = KantiRnPlaybackStats(
                framesWritten = session.framesWritten.get(),
                playbackHeadPosition = headPos,
                audioFocusGranted = session.audioFocusGranted,
                stoppedEarly = session.cancelled.get()
            )
            activeSession.compareAndSet(session, null)
            releaseSession(session)
        }
    }

    fun stopPlayback() {
        val prev = activeSession.getAndSet(null) ?: return
        prev.cancelled.set(true)
        synchronized(prev.stateLock) {
            if (!prev.released.get()) {
                runCatching { prev.track.pause() }
                runCatching { prev.track.flush() }
                runCatching { prev.track.stop() }
            }
        }
    }

    private fun releaseSession(session: PlaybackSession) {
        synchronized(session.stateLock) {
            if (session.released.compareAndSet(false, true)) {
                runCatching { session.track.stop() }
                runCatching { session.track.release() }
            }
        }
        val am = session.audioManager
        if (am != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && session.focusRequest is AudioFocusRequest) {
                runCatching { am.abandonAudioFocusRequest(session.focusRequest) }
            } else if (session.focusListener != null) {
                @Suppress("DEPRECATION")
                runCatching { am.abandonAudioFocus(session.focusListener) }
            }
        }
    }
}
