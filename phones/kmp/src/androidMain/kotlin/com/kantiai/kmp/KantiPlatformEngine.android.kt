package com.kantiai.kmp

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

internal object KantiJniBridge {
    init {
        System.loadLibrary("kanti_kmp_jni")
    }

    fun interface ChunkListener {
        fun onChunk(pcm: ShortArray)
    }

    external fun nativeInit()
    external fun nativeSay(text: String, seed: Int): ShortArray?
    external fun nativeStream(text: String, seed: Int, listener: ChunkListener): Int
}

data class KantiAndroidPlaybackStats(
    val framesWritten: Long,
    val playbackHeadPosition: Int,
    val audioFocusGranted: Boolean,
    val stoppedEarly: Boolean
)

object KantiAndroidAudio {
    @Volatile
    var lastStats: KantiAndroidPlaybackStats = KantiAndroidPlaybackStats(0L, 0, false, false)
        internal set

    fun configure(context: Context) {
        KantiKmpContextHolder.appContext = context.applicationContext
    }
}

internal actual object KantiPlatformEngine {
    private class Session(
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

    private val activeSession = AtomicReference<Session?>(null)

    actual fun warmUp() {
        KantiJniBridge.nativeInit()
    }

    actual fun sayBlocking(text: String, seed: Int): ShortArray {
        return KantiJniBridge.nativeSay(text, seed)
            ?: throw KantiException(
                KantiException.ErrorCode.SYNTHESIS_FAILED,
                "Kanti Tiny produced no speech for the input text."
            )
    }

    actual fun streamBlocking(text: String, seed: Int, onChunk: (ShortArray) -> Unit): Int {
        return KantiJniBridge.nativeStream(text, seed) { chunk -> onChunk(chunk) }
    }

    actual suspend fun speakStreaming(text: String, seed: Int, sampleRate: Int) =
        withContext(Dispatchers.Default) {
            playWithSession(sampleRate) { session ->
                val total = KantiJniBridge.nativeStream(text, seed) { chunk ->
                    if (session.cancelled.get() || activeSession.get() !== session) return@nativeStream
                    var offset = 0
                    var zeroRetries = 0
                    while (offset < chunk.size && !session.cancelled.get() && activeSession.get() === session) {
                        val remaining = chunk.size - offset
                        val written = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            session.track.write(chunk, offset, remaining, AudioTrack.WRITE_BLOCKING)
                        } else {
                            session.track.write(chunk, offset, remaining)
                        }
                        if (session.cancelled.get() || activeSession.get() !== session) break
                        if (written < 0) break
                        if (written == 0) {
                            zeroRetries++
                            if (zeroRetries > 200) break
                            try { Thread.sleep(5L) } catch (_: InterruptedException) { Thread.currentThread().interrupt(); break }
                            continue
                        }
                        zeroRetries = 0
                        session.framesWritten.addAndGet(written.toLong())
                        offset += written
                    }
                }
                if (total <= 0 && !session.cancelled.get()) {
                    throw KantiException(
                        KantiException.ErrorCode.SYNTHESIS_FAILED,
                        "Kanti Tiny produced no speech for the input text."
                    )
                }
            }
        }

    actual suspend fun playPcm(pcm: ShortArray, sampleRate: Int) = withContext(Dispatchers.Default) {
        playWithSession(sampleRate) { session ->
            var offset = 0
            var zeroRetries = 0
            while (offset < pcm.size && !session.cancelled.get() && activeSession.get() === session) {
                val remaining = minOf(1920, pcm.size - offset)
                val written = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    session.track.write(pcm, offset, remaining, AudioTrack.WRITE_BLOCKING)
                } else {
                    session.track.write(pcm, offset, remaining)
                }
                if (session.cancelled.get() || activeSession.get() !== session) break
                if (written < 0) break
                if (written == 0) {
                    zeroRetries++
                    if (zeroRetries > 200) break
                    try { Thread.sleep(5L) } catch (_: InterruptedException) { Thread.currentThread().interrupt(); break }
                    continue
                }
                zeroRetries = 0
                session.framesWritten.addAndGet(written.toLong())
                offset += written
            }
        }
    }

    private fun playWithSession(sampleRate: Int, feed: (Session) -> Unit) {
        stopPlayback()
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBuf <= 0) {
            throw KantiException(
                KantiException.ErrorCode.AUDIO_ERROR,
                "AudioTrack rejected format (code $minBuf)."
            )
        }
        val bufferSize = maxOf(minBuf * 2, sampleRate / 5 * 2)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(sampleRate)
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
            throw KantiException(KantiException.ErrorCode.AUDIO_ERROR, "AudioTrack failed to initialize.")
        }

        val ctx = KantiKmpContextHolder.appContext
        var audioManager: AudioManager? = null
        var focusRequest: Any? = null
        var focusListener: AudioManager.OnAudioFocusChangeListener? = null
        var focusGranted = false
        if (ctx != null) {
            audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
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

        val session = Session(track, audioManager, focusRequest, focusListener, focusGranted)
        activeSession.set(session)
        try {
            track.play()
            feed(session)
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
            KantiAndroidAudio.lastStats = KantiAndroidPlaybackStats(
                framesWritten = session.framesWritten.get(),
                playbackHeadPosition = headPos,
                audioFocusGranted = session.audioFocusGranted,
                stoppedEarly = session.cancelled.get()
            )
            activeSession.compareAndSet(session, null)
            releaseSession(session)
        }
    }

    actual fun stopPlayback() {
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

    private fun releaseSession(session: Session) {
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
