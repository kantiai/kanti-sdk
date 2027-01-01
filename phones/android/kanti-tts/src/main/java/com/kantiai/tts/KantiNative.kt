package com.kantiai.tts

/**
 * Low-level JNI binding to the native Kanti Tiny C99 engine.
 */
internal object KantiNative {
    @Volatile
    private var loaded = false

    fun ensureLoaded() {
        if (!loaded) {
            synchronized(this) {
                if (!loaded) {
                    val customPath = System.getProperty("kanti.native.path")
                    if (!customPath.isNullOrBlank()) {
                        System.load(customPath)
                    } else {
                        System.loadLibrary("kanti_tts")
                    }
                    loaded = true
                }
            }
        }
    }

    fun interface ChunkListener {
        fun onChunk(pcm: ShortArray)
    }

    external fun nativeInit()
    external fun nativeSay(text: String, seed: Int, speed: Float): ShortArray?
    external fun nativeStream(text: String, seed: Int, speed: Float, listener: ChunkListener): Int
}
