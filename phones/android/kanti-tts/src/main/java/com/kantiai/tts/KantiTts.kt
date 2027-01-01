package com.kantiai.tts

import android.content.Context
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.channels.trySendBlocking
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.channelFlow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.util.concurrent.atomic.AtomicReference

/**
 * Kanti Tiny English text to speech for Android (24 kHz mono 16-bit PCM).
 *
 * Calls serialize behind a mutex and run on Dispatchers.Default so the UI thread
 * is never blocked.
 */
object KantiTts {
    /** Output sample rate in Hz (24000). */
    const val SAMPLE_RATE: Int = 24000

    /** Default deterministic seed (0x5EED1234). */
    const val DEFAULT_SEED: Int = 0x5EED1234

    private val engineMutex = Mutex()
    private val player by lazy { KantiAudioPlayer() }
    private val activeSpeakJob = AtomicReference<Job?>(null)

    /**
     * Optional manual context configuration for audio focus if ContentProvider auto-init
     * is disabled in the host app.
     */
    fun configure(context: Context) {
        KantiContextHolder.appContext = context.applicationContext
    }

    /** Snapshot of the most recent AudioTrack playback session. */
    fun lastPlaybackStats(): KantiPlaybackStats = player.lastStats

    /** Unpack voice tables ahead of time. */
    suspend fun warmUp() = withContext(Dispatchers.Default) {
        engineMutex.withLock {
            KantiNative.ensureLoaded()
            KantiNative.nativeInit()
        }
    }

    /** Synthesize 24 kHz mono 16-bit PCM samples off the UI thread. */
    suspend fun say(text: String, seed: Int = DEFAULT_SEED): ShortArray = say(text, 1f, seed)

    /**
     * The same at another speaking speed: from 0.5 (half as fast) to 2 (twice as fast).
     * The normal speed is 1. Values beyond that range are held at its ends.
     */
    suspend fun say(text: String, speed: Float, seed: Int = DEFAULT_SEED): ShortArray {
        validate(text)
        return withContext(Dispatchers.Default) {
            engineMutex.withLock {
                sayLocked(text, seed, speed)
            }
        }
    }

    /** Synthesize a complete 24 kHz mono 16-bit WAV byte array off the UI thread. */
    suspend fun sayWav(text: String, seed: Int = DEFAULT_SEED): ByteArray = sayWav(text, 1f, seed)

    /** The same at another speaking speed, from 0.5 to 2. */
    suspend fun sayWav(text: String, speed: Float, seed: Int = DEFAULT_SEED): ByteArray {
        val pcm = say(text, speed, seed)
        return KantiWav.encode(pcm, SAMPLE_RATE)
    }

    /**
     * Stream 192-sample (8 ms) PCM chunks as a Kotlin Flow on Dispatchers.Default.
     */
    fun stream(text: String, seed: Int = DEFAULT_SEED): Flow<ShortArray> = stream(text, 1f, seed)

    /** The same at another speaking speed, from 0.5 to 2. */
    fun stream(text: String, speed: Float, seed: Int = DEFAULT_SEED): Flow<ShortArray> = channelFlow {
        validate(text)
        engineMutex.withLock {
            KantiNative.ensureLoaded()
            val total = KantiNative.nativeStream(text, effectiveSeed(seed), heldSpeed(speed)) { chunk ->
                trySendBlocking(chunk)
            }
            if (total <= 0) {
                throw KantiException(
                    KantiException.ErrorCode.SYNTHESIS_FAILED,
                    "Kanti Tiny produced no speech for the input text."
                )
            }
        }
    }.flowOn(Dispatchers.Default)

    /**
     * Stream 192-sample (8 ms) chunks directly to a callback off the UI thread.
     * Returns total sample count emitted.
     */
    suspend fun stream(
        text: String,
        seed: Int = DEFAULT_SEED,
        onSamples: (ShortArray) -> Unit
    ): Int = stream(text, 1f, seed, onSamples)

    /** The same at another speaking speed, from 0.5 to 2. */
    suspend fun stream(
        text: String,
        speed: Float,
        seed: Int = DEFAULT_SEED,
        onSamples: (ShortArray) -> Unit
    ): Int {
        validate(text)
        return withContext(Dispatchers.Default) {
            engineMutex.withLock {
                KantiNative.ensureLoaded()
                val total = KantiNative.nativeStream(text, effectiveSeed(seed), heldSpeed(speed)) { chunk ->
                    onSamples(chunk)
                }
                if (total <= 0) {
                    throw KantiException(
                        KantiException.ErrorCode.SYNTHESIS_FAILED,
                        "Kanti Tiny produced no speech for the input text."
                    )
                }
                total
            }
        }
    }

    /**
     * Synthesize off the UI thread and play speech through Android AudioTrack.
     */
    suspend fun speak(text: String, seed: Int = DEFAULT_SEED) = speak(text, 1f, seed)

    /** The same at another speaking speed, from 0.5 to 2. */
    suspend fun speak(text: String, speed: Float, seed: Int = DEFAULT_SEED) {
        validate(text)
        withContext(Dispatchers.Default) {
            val myJob = currentCoroutineContext()[Job]
            activeSpeakJob.set(myJob)
            engineMutex.withLock {
                KantiNative.ensureLoaded()
                val session = player.startSession()
                try {
                    val total = KantiNative.nativeStream(text, effectiveSeed(seed), heldSpeed(speed)) { chunk ->
                        if (player.isCancelled(session)) return@nativeStream
                        player.write(session, chunk)
                    }
                    if (total <= 0 && !session.cancelled.get()) {
                        throw KantiException(
                            KantiException.ErrorCode.SYNTHESIS_FAILED,
                            "Kanti Tiny produced no speech for the input text."
                        )
                    }
                } catch (ce: CancellationException) {
                    player.stop()
                    if (!session.cancelled.get()) {
                        throw ce
                    }
                } finally {
                    player.finish(session)
                    activeSpeakJob.compareAndSet(myJob, null)
                }
            }
        }
    }

    /** Stop any active AudioTrack playback immediately. */
    fun stop() {
        player.stop()
        activeSpeakJob.getAndSet(null)?.cancel()
    }

    private fun sayLocked(text: String, seed: Int, speed: Float): ShortArray {
        KantiNative.ensureLoaded()
        return KantiNative.nativeSay(text, effectiveSeed(seed), heldSpeed(speed))
            ?: throw KantiException(
                KantiException.ErrorCode.SYNTHESIS_FAILED,
                "Kanti Tiny produced no speech for the input text."
            )
    }

    private fun effectiveSeed(seed: Int): Int = if (seed == 0) DEFAULT_SEED else seed

    // The engine holds everything above 2 at 2, but reads 0 and below as 1.
    private fun heldSpeed(speed: Float): Float = if (speed < 0.5f) 0.5f else speed

    private fun validate(text: String) {
        if (text.isBlank()) {
            throw KantiException(
                KantiException.ErrorCode.EMPTY_TEXT,
                "Text must not be empty or whitespace."
            )
        }
    }
}
