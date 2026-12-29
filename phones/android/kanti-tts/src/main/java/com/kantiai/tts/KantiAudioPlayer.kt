package com.kantiai.tts

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

/**
 * Snapshot of the most recent AudioTrack playback session.
 */
data class KantiPlaybackStats(
    val framesWritten: Long,
    val playbackHeadPosition: Int,
    val audioFocusGranted: Boolean,
    val stoppedEarly: Boolean
)

/**
 * Streams 24 kHz mono 16-bit PCM chunks directly into Android AudioTrack with
 * API 21+ support, Android audio focus handling, thread-safe stop, and tail drain.
 */
internal class KantiAudioPlayer {
    internal class PlaybackSession(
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

    private val activeSession = AtomicReference<PlaybackSession?>(null)
    @Volatile
    var lastStats: KantiPlaybackStats = KantiPlaybackStats(0L, 0, false, false)
        private set

    fun startSession(context: Context? = KantiContextHolder.appContext): PlaybackSession {
        stop()
        val minBuf = AudioTrack.getMinBufferSize(
            KantiTts.SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBuf <= 0) {
            throw KantiException(
                KantiException.ErrorCode.AUDIO_ERROR,
                "AudioTrack rejected 24 kHz mono 16-bit format (code $minBuf)."
            )
        }
        val bufferSize = maxOf(minBuf * 2, KantiTts.SAMPLE_RATE / 5 * 2)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(KantiTts.SAMPLE_RATE)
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
            throw KantiException(
                KantiException.ErrorCode.AUDIO_ERROR,
                "AudioTrack failed to initialize."
            )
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
                        stop()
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

        val session = PlaybackSession(
            track = track,
            audioManager = audioManager,
            focusRequest = focusRequest,
            focusListener = focusListener,
            audioFocusGranted = focusGranted
        )
        activeSession.set(session)
        track.play()
        return session
    }

    fun isCancelled(session: PlaybackSession): Boolean {
        return session.cancelled.get() || activeSession.get() !== session
    }

    fun write(session: PlaybackSession, chunk: ShortArray): Boolean {
        var offset = 0
        var zeroRetries = 0
        while (offset < chunk.size && !isCancelled(session)) {
            val remaining = chunk.size - offset
            val written = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                session.track.write(chunk, offset, remaining, AudioTrack.WRITE_BLOCKING)
            } else {
                session.track.write(chunk, offset, remaining)
            }
            if (isCancelled(session)) {
                return false
            }
            if (written < 0) {
                throw KantiException(
                    KantiException.ErrorCode.AUDIO_ERROR,
                    "AudioTrack.write failed with code $written."
                )
            }
            if (written == 0) {
                zeroRetries++
                if (zeroRetries > 200) break
                try {
                    Thread.sleep(5L)
                } catch (_: InterruptedException) {
                    Thread.currentThread().interrupt()
                    break
                }
                continue
            }
            zeroRetries = 0
            session.framesWritten.addAndGet(written.toLong())
            offset += written
        }
        return !isCancelled(session)
    }

    fun finish(session: PlaybackSession) {
        val stoppedEarly = session.cancelled.get()
        if (!stoppedEarly) {
            runCatching { session.track.stop() }
            // Allow buffered PCM in AudioTrack to drain briefly before releasing.
            val targetFrames = session.framesWritten.get()
            if (targetFrames > 0L) {
                val deadlineNs = System.nanoTime() + 600_000_000L
                while (!session.cancelled.get() && System.nanoTime() < deadlineNs) {
                    val head = runCatching { session.track.playbackHeadPosition }.getOrDefault(0)
                    if (head >= targetFrames) break
                    try {
                        Thread.sleep(10L)
                    } catch (_: InterruptedException) {
                        Thread.currentThread().interrupt()
                        break
                    }
                }
            }
        }

        val headPos = runCatching { session.track.playbackHeadPosition }.getOrDefault(0)
        lastStats = KantiPlaybackStats(
            framesWritten = session.framesWritten.get(),
            playbackHeadPosition = headPos,
            audioFocusGranted = session.audioFocusGranted,
            stoppedEarly = session.cancelled.get()
        )

        activeSession.compareAndSet(session, null)
        releaseSession(session)
    }

    fun stop() {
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
