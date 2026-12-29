package com.kantiai.kmp

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.channels.trySendBlocking
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.channelFlow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

class KantiException(
    val code: ErrorCode,
    message: String,
    cause: Throwable? = null
) : RuntimeException(message, cause) {
    enum class ErrorCode {
        EMPTY_TEXT,
        SYNTHESIS_FAILED,
        AUDIO_ERROR
    }
}

internal expect object KantiPlatformEngine {
    fun warmUp()
    fun sayBlocking(text: String, seed: Int): ShortArray
    fun streamBlocking(text: String, seed: Int, onChunk: (ShortArray) -> Unit): Int
    suspend fun speakStreaming(text: String, seed: Int, sampleRate: Int)
    suspend fun playPcm(pcm: ShortArray, sampleRate: Int)
    fun stopPlayback()
}

/**
 * Kanti Tiny English text to speech for Kotlin Multiplatform (24 kHz mono 16-bit PCM).
 */
object KantiTts {
    const val SAMPLE_RATE: Int = 24000
    const val DEFAULT_SEED: Int = 0x5EED1234

    private val gate = Mutex()

    suspend fun warmUp() = withContext(Dispatchers.Default) {
        gate.withLock {
            KantiPlatformEngine.warmUp()
        }
    }

    suspend fun say(text: String, seed: Int = DEFAULT_SEED): ShortArray {
        validate(text)
        val useSeed = if (seed == 0) DEFAULT_SEED else seed
        return withContext(Dispatchers.Default) {
            gate.withLock {
                KantiPlatformEngine.sayBlocking(text, useSeed)
            }
        }
    }

    suspend fun sayWav(text: String, seed: Int = DEFAULT_SEED): ByteArray {
        val pcm = say(text, seed)
        return encodeWav(pcm, SAMPLE_RATE)
    }

    fun stream(text: String, seed: Int = DEFAULT_SEED): Flow<ShortArray> = channelFlow {
        validate(text)
        val useSeed = if (seed == 0) DEFAULT_SEED else seed
        gate.withLock {
            val total = KantiPlatformEngine.streamBlocking(text, useSeed) { chunk ->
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

    suspend fun stream(
        text: String,
        seed: Int = DEFAULT_SEED,
        onSamples: (ShortArray) -> Unit
    ): Int {
        validate(text)
        val useSeed = if (seed == 0) DEFAULT_SEED else seed
        return withContext(Dispatchers.Default) {
            gate.withLock {
                val total = KantiPlatformEngine.streamBlocking(text, useSeed, onSamples)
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

    suspend fun speak(text: String, seed: Int = DEFAULT_SEED) {
        validate(text)
        val useSeed = if (seed == 0) DEFAULT_SEED else seed
        withContext(Dispatchers.Default) {
            gate.withLock {
                KantiPlatformEngine.speakStreaming(text, useSeed, SAMPLE_RATE)
            }
        }
    }

    fun stop() {
        KantiPlatformEngine.stopPlayback()
    }

    fun encodeWav(pcm: ShortArray, sampleRate: Int = SAMPLE_RATE): ByteArray {
        val dataBytes = pcm.size * 2
        val out = ByteArray(44 + dataBytes)
        fun putAscii(off: Int, s: String) {
            for (i in s.indices) out[off + i] = s[i].code.toByte()
        }
        fun putLE16(off: Int, v: Int) {
            out[off] = (v and 0xFF).toByte()
            out[off + 1] = ((v ushr 8) and 0xFF).toByte()
        }
        fun putLE32(off: Int, v: Int) {
            out[off] = (v and 0xFF).toByte()
            out[off + 1] = ((v ushr 8) and 0xFF).toByte()
            out[off + 2] = ((v ushr 16) and 0xFF).toByte()
            out[off + 3] = ((v ushr 24) and 0xFF).toByte()
        }
        putAscii(0, "RIFF")
        putLE32(4, 36 + dataBytes)
        putAscii(8, "WAVEfmt ")
        putLE32(16, 16)
        putLE16(20, 1)
        putLE16(22, 1)
        putLE32(24, sampleRate)
        putLE32(28, sampleRate * 2)
        putLE16(32, 2)
        putLE16(34, 16)
        putAscii(36, "data")
        putLE32(40, dataBytes)
        for (i in pcm.indices) {
            putLE16(44 + i * 2, pcm[i].toInt())
        }
        return out
    }

    private fun validate(text: String) {
        if (text.isBlank()) {
            throw KantiException(
                KantiException.ErrorCode.EMPTY_TEXT,
                "Text must not be empty or whitespace."
            )
        }
    }
}
