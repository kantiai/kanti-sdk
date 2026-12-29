package com.kantiai.flutter

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

class KantiTtsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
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

    private lateinit var channel: MethodChannel
    private var appContext: Context? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioExecutor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "kanti-flutter-audio").apply { isDaemon = true }
    }
    private val activeSession = AtomicReference<PlaybackSession?>(null)

    @Volatile
    private var lastFramesWritten: Long = 0L

    @Volatile
    private var lastHeadPosition: Int = 0

    @Volatile
    private var lastFocusGranted: Boolean = false

    @Volatile
    private var lastStoppedEarly: Boolean = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.kantiai.kanti_tts/audio")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        stopPlayback()
        channel.setMethodCallHandler(null)
        appContext = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "playPcm" -> {
                val pcm = call.argument<ByteArray>("pcm")
                val rate = call.argument<Int>("sampleRate") ?: 24000
                if (pcm == null) {
                    result.error("AUDIO_ERROR", "Missing PCM bytes", null)
                    return
                }
                audioExecutor.execute {
                    try {
                        playBlocking(pcm, rate)
                        mainHandler.post { result.success(null) }
                    } catch (t: Throwable) {
                        mainHandler.post { result.error("AUDIO_ERROR", t.message, null) }
                    }
                }
            }
            "stop" -> {
                stopPlayback()
                result.success(null)
            }
            "getLastPlaybackStats" -> {
                result.success(
                    mapOf(
                        "framesWritten" to lastFramesWritten,
                        "playbackHeadPosition" to lastHeadPosition,
                        "audioFocusGranted" to lastFocusGranted,
                        "stoppedEarly" to lastStoppedEarly
                    )
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun playBlocking(bytes: ByteArray, sampleRate: Int) {
        stopPlayback()
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        if (minBuf <= 0) {
            throw IllegalStateException("AudioTrack rejected format (code $minBuf).")
        }
        val bufferSize = maxOf(minBuf * 2, 9600)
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
            throw IllegalStateException("AudioTrack failed to initialize.")
        }

        val ctx = appContext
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

        val session = PlaybackSession(track, audioManager, focusRequest, focusListener, focusGranted)
        activeSession.set(session)
        try {
            track.play()
            var offset = 0
            var zeroRetries = 0
            while (offset < bytes.size && !session.cancelled.get() && activeSession.get() === session) {
                val remaining = minOf(3840, bytes.size - offset)
                val n = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    track.write(bytes, offset, remaining, AudioTrack.WRITE_BLOCKING)
                } else {
                    track.write(bytes, offset, remaining)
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
            lastFramesWritten = session.framesWritten.get()
            lastHeadPosition = runCatching { track.playbackHeadPosition }.getOrDefault(0)
            lastFocusGranted = session.audioFocusGranted
            lastStoppedEarly = session.cancelled.get()
            activeSession.compareAndSet(session, null)
            releaseSession(session)
        }
    }

    private fun stopPlayback() {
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
