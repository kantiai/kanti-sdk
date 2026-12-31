package com.kantiai.kmp

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.nio.file.Files
import java.util.concurrent.atomic.AtomicReference
import javax.sound.sampled.AudioFormat
import javax.sound.sampled.AudioSystem
import javax.sound.sampled.SourceDataLine

internal object KantiJniBridge {
    @Volatile
    private var loaded = false

    fun ensureLoaded() {
        if (!loaded) {
            synchronized(this) {
                if (!loaded) {
                    val path = System.getProperty("kanti.native.path")
                    when {
                        !path.isNullOrBlank() -> System.load(path)
                        !loadBundled() -> System.loadLibrary("kanti_kmp_jni")
                    }
                    loaded = true
                }
            }
        }
    }

    // The jar carries the library for eight systems. Java can only load a file, so copy out the one that fits.
    private fun loadBundled(): Boolean {
        val osName = System.getProperty("os.name").lowercase()
        val arch = when (System.getProperty("os.arch").lowercase()) {
            "aarch64", "arm64" -> "arm64"
            "amd64", "x86_64" -> "x64"
            else -> return false
        }
        val (os, file) = when {
            osName.startsWith("mac") -> "osx" to "libkanti_kmp_jni.dylib"
            osName.startsWith("windows") -> "win" to "kanti_kmp_jni.dll"
            osName.startsWith("linux") -> "linux" to "libkanti_kmp_jni.so"
            else -> return false
        }
        val systems = if (os == "linux") listOf("linux-$arch", "linux-musl-$arch") else listOf("$os-$arch")
        for (system in systems) {
            val input = KantiJniBridge::class.java.getResourceAsStream("/com/kantiai/kmp/native/$system/$file") ?: continue
            val folder = Files.createTempDirectory("kanti").toFile()
            val copy = File(folder, file)
            copy.deleteOnExit()
            folder.deleteOnExit()
            input.use { from -> copy.outputStream().use { from.copyTo(it) } }
            try {
                System.load(copy.path)
                return true
            } catch (wrongSystem: UnsatisfiedLinkError) {
                if (system == systems.last()) throw wrongSystem
            }
        }
        return false
    }

    fun interface ChunkListener {
        fun onChunk(pcm: ShortArray)
    }

    external fun nativeInit()
    external fun nativeSay(text: String, seed: Int): ShortArray?
    external fun nativeStream(text: String, seed: Int, listener: ChunkListener): Int
}

internal actual object KantiPlatformEngine {
    private val activeLine = AtomicReference<SourceDataLine?>(null)
    @Volatile
    private var stopGeneration: Long = 0L

    actual fun warmUp() {
        KantiJniBridge.ensureLoaded()
        KantiJniBridge.nativeInit()
    }

    actual fun sayBlocking(text: String, seed: Int): ShortArray {
        KantiJniBridge.ensureLoaded()
        return KantiJniBridge.nativeSay(text, seed)
            ?: throw KantiException(
                KantiException.ErrorCode.SYNTHESIS_FAILED,
                "Kanti Tiny produced no speech for the input text."
            )
    }

    actual fun streamBlocking(text: String, seed: Int, onChunk: (ShortArray) -> Unit): Int {
        KantiJniBridge.ensureLoaded()
        return KantiJniBridge.nativeStream(text, seed) { chunk -> onChunk(chunk) }
    }

    actual suspend fun speakStreaming(text: String, seed: Int, sampleRate: Int) {
        val startGen = stopGeneration
        val pcm = sayBlocking(text, seed)
        if (stopGeneration == startGen) {
            playPcm(pcm, sampleRate)
        }
    }

    actual suspend fun playPcm(pcm: ShortArray, sampleRate: Int) = withContext(Dispatchers.IO) {
        stopPlayback()
        val format = AudioFormat(sampleRate.toFloat(), 16, 1, true, false)
        val line = AudioSystem.getSourceDataLine(format)
        activeLine.set(line)
        try {
            line.open(format)
            line.start()
            val bytes = ByteArray(pcm.size * 2)
            for (i in pcm.indices) {
                val v = pcm[i].toInt()
                bytes[i * 2] = (v and 0xFF).toByte()
                bytes[i * 2 + 1] = ((v ushr 8) and 0xFF).toByte()
            }
            line.write(bytes, 0, bytes.size)
            line.drain()
        } finally {
            if (activeLine.compareAndSet(line, null)) {
                runCatching { line.stop() }
                runCatching { line.close() }
            }
        }
    }

    actual fun stopPlayback() {
        stopGeneration += 1L
        val prev = activeLine.getAndSet(null) ?: return
        runCatching { prev.stop() }
        runCatching { prev.flush() }
        runCatching { prev.close() }
    }
}
