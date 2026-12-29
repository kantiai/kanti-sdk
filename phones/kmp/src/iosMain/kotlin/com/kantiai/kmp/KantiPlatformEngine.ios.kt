package com.kantiai.kmp

import com.kantiai.kmp.cinterop.kt_init
import com.kantiai.kmp.cinterop.kt_say
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.StableRef
import kotlinx.cinterop.asStableRef
import kotlinx.cinterop.get
import kotlinx.cinterop.set
import kotlinx.cinterop.staticCFunction
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import platform.AVFAudio.AVAudioCommonFormat
import platform.AVFAudio.AVAudioEngine
import platform.AVFAudio.AVAudioFormat
import platform.AVFAudio.AVAudioPCMBuffer
import platform.AVFAudio.AVAudioPlayerNode
import platform.AVFAudio.AVAudioPlayerNodeCompletionDataPlayedBack
import platform.AVFAudio.AVAudioSession
import platform.AVFAudio.AVAudioSessionCategoryOptionDuckOthers
import platform.AVFAudio.AVAudioSessionCategoryPlayback
import platform.AVFAudio.AVAudioSessionModeSpokenAudio
import platform.AVFAudio.AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
import platform.AVFAudio.setActive
import platform.Foundation.NSLock
import platform.darwin.dispatch_semaphore_create
import platform.darwin.dispatch_semaphore_signal
import platform.darwin.dispatch_semaphore_wait
import platform.darwin.DISPATCH_TIME_FOREVER

@OptIn(ExperimentalForeignApi::class)
internal actual object KantiPlatformEngine {
    private val audioLock = NSLock()
    private var engine: AVAudioEngine? = null
    private var playerNode: AVAudioPlayerNode? = null
    private var initialized: Boolean = false
    private var generation: Long = 0L

    private class ChunkCollector(val onChunk: (ShortArray) -> Unit)

    actual fun warmUp() {
        if (!initialized) {
            kt_init()
            initialized = true
        }
    }

    actual fun sayBlocking(text: String, seed: Int): ShortArray {
        val chunks = mutableListOf<ShortArray>()
        var total = 0
        val rc = streamBlocking(text, seed) { c ->
            chunks.add(c)
            total += c.size
        }
        if (rc <= 0 || total <= 0) {
            throw KantiException(
                KantiException.ErrorCode.SYNTHESIS_FAILED,
                "Kanti Tiny produced no speech for the input text."
            )
        }
        val out = ShortArray(total)
        var pos = 0
        for (c in chunks) {
            c.copyInto(out, pos)
            pos += c.size
        }
        return out
    }

    actual fun streamBlocking(text: String, seed: Int, onChunk: (ShortArray) -> Unit): Int {
        warmUp()
        val ref = StableRef.create(ChunkCollector(onChunk))
        return try {
            kt_say(
                text,
                seed.toUInt(),
                staticCFunction { pcmPtr, count, userPtr ->
                    if (pcmPtr != null && count > 0 && userPtr != null) {
                        val collector = userPtr.asStableRef<ChunkCollector>().get()
                        val arr = ShortArray(count) { idx -> pcmPtr[idx] }
                        collector.onChunk(arr)
                    }
                },
                ref.asCPointer()
            )
        } finally {
            ref.dispose()
        }
    }

    actual suspend fun speakStreaming(text: String, seed: Int, sampleRate: Int) {
        val startGen: Long
        audioLock.lock()
        startGen = generation
        audioLock.unlock()

        val pcm = sayBlocking(text, seed)

        audioLock.lock()
        val cancelled = (generation != startGen)
        audioLock.unlock()
        if (!cancelled) {
            playPcm(pcm, sampleRate)
        }
    }

    actual suspend fun playPcm(pcm: ShortArray, sampleRate: Int) = withContext(Dispatchers.Default) {
        val session = AVAudioSession.sharedInstance()
        session.setCategory(
            AVAudioSessionCategoryPlayback,
            AVAudioSessionModeSpokenAudio,
            AVAudioSessionCategoryOptionDuckOthers,
            null
        )
        session.setActive(true, null)

        val format = AVAudioFormat(
            commonFormat = AVAudioCommonFormat.AVAudioPCMFormatFloat32,
            sampleRate = sampleRate.toDouble(),
            channels = 1u,
            interleaved = false
        ) ?: throw KantiException(KantiException.ErrorCode.AUDIO_ERROR, "Invalid AVAudioFormat.")

        val buffer = AVAudioPCMBuffer(format, pcm.size.toUInt())
        buffer.frameLength = pcm.size.toUInt()
        val channel = buffer.floatChannelData?.get(0)
            ?: throw KantiException(KantiException.ErrorCode.AUDIO_ERROR, "Missing channel buffer.")
        for (i in pcm.indices) {
            channel[i] = pcm[i].toFloat() / 32768.0f
        }

        val node: AVAudioPlayerNode
        val myGen: Long
        audioLock.lock()
        try {
            generation += 1L
            myGen = generation
            val eng = engine ?: AVAudioEngine().also { e ->
                val n = AVAudioPlayerNode()
                e.attachNode(n)
                e.connect(n, e.mainMixerNode, format)
                engine = e
                playerNode = n
            }
            node = playerNode!!
            node.stop()
            node.reset()
            if (!eng.running) {
                eng.startAndReturnError(null)
            }
        } finally {
            audioLock.unlock()
        }

        val sem = dispatch_semaphore_create(0)
        node.scheduleBuffer(buffer, AVAudioPlayerNodeCompletionDataPlayedBack) {
            dispatch_semaphore_signal(sem)
        }
        node.play()
        dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER)

        audioLock.lock()
        val isCurrent = (generation == myGen)
        audioLock.unlock()
        if (isCurrent) {
            session.setActive(false, AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation, null)
        }
    }

    actual fun stopPlayback() {
        audioLock.lock()
        generation += 1L
        val node = playerNode
        val eng = engine
        audioLock.unlock()
        node?.stop()
        node?.reset()
        eng?.pause()
        AVAudioSession.sharedInstance().setActive(
            false,
            AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation,
            null
        )
    }
}
