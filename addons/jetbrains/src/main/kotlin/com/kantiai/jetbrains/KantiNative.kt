package com.kantiai.jetbrains

open class KantiException(message: String) : RuntimeException(message)
class KantiEmptyTextException(message: String = "Text to speak must not be empty.") : KantiException(message)
class KantiSynthesisException(message: String = "Kanti Tiny could not synthesize text.") : KantiException(message)

fun interface KantiSampleSink {
    fun onSamples(pcm: ShortArray): Boolean
}

object KantiNative {
    const val SAMPLE_RATE: Int = 24000
    const val DEFAULT_SEED: Int = 0x5EED1234

    @Volatile
    private var loaded: Boolean = false

    private fun platformTag(): String {
        val os = System.getProperty("os.name", "").lowercase()
        val arch = System.getProperty("os.arch", "").lowercase()
        val isArm = arch.contains("aarch64") || arch.contains("arm64")
        return when {
            os.contains("mac") || os.contains("darwin") -> if (isArm) "darwin-arm64" else "darwin-x86_64"
            os.contains("win") -> "windows-x86_64"
            else -> if (isArm) "linux-aarch64" else "linux-x86_64"
        }
    }

    @Synchronized
    fun ensureLoaded() {
        if (loaded) return
        val explicit = System.getProperty("kanti.jni.path")
        if (!explicit.isNullOrBlank()) {
            System.load(explicit)
        } else {
            val libFileName = System.mapLibraryName("kanti_jni")
            val tag = platformTag()
            val codeSrc = KantiNative::class.java.protectionDomain?.codeSource?.location
            val bundled = codeSrc?.let { loc ->
                val jarDir = java.io.File(loc.toURI()).parentFile
                listOf(
                    java.io.File(jarDir?.parentFile, "native/$tag/$libFileName"),
                    java.io.File(jarDir?.parentFile, "native/$libFileName"),
                    java.io.File(jarDir, "$tag/$libFileName"),
                    java.io.File(jarDir, libFileName)
                ).firstOrNull { it.isFile }
            }
            if (bundled != null) {
                System.load(bundled.absolutePath)
            } else {
                System.loadLibrary("kanti_jni")
            }
        }
        nativeInit()
        loaded = true
    }

    fun say(text: String, seed: Int = DEFAULT_SEED): ShortArray {
        if (text.isBlank()) throw KantiEmptyTextException()
        ensureLoaded()
        return nativeSay(text, seed)
    }

    fun sayWav(text: String, seed: Int = DEFAULT_SEED): ByteArray {
        if (text.isBlank()) throw KantiEmptyTextException()
        ensureLoaded()
        return nativeSayWav(text, seed)
    }

    fun stream(text: String, seed: Int = DEFAULT_SEED, onSamples: KantiSampleSink): Int {
        if (text.isBlank()) throw KantiEmptyTextException()
        ensureLoaded()
        return nativeStream(text, seed, onSamples)
    }

    @JvmStatic
    private external fun nativeInit()

    @JvmStatic
    private external fun nativeSay(text: String, seed: Int): ShortArray

    @JvmStatic
    private external fun nativeSayWav(text: String, seed: Int): ByteArray

    @JvmStatic
    private external fun nativeStream(text: String, seed: Int, callback: KantiSampleSink): Int
}
