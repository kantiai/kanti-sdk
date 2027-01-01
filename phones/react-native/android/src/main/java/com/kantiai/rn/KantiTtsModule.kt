package com.kantiai.rn

import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.modules.core.DeviceEventManagerModule

class KantiTtsModule(reactContext: ReactApplicationContext) :
    NativeKantiTtsSpec(reactContext) {

    companion object {
        const val NAME = "KantiTts"
    }

    override fun getName(): String = NAME

    override fun getTypedExportedConstants(): Map<String, Any> = mapOf(
        "sampleRate" to 24000.0,
        "defaultSeed" to 0x5EED1234.toDouble()
    )

    // JavaScript sends a number up to 2^32 - 1; the engine takes the same 32 bits.
    private fun seedOf(seed: Double): Int = seed.toLong().toInt()

    fun getLastPlaybackStats(): KantiRnPlaybackStats = KantiRnNative.lastStats

    override fun warmUp(promise: Promise) {
        KantiRnNative.worker.execute {
            try {
                KantiRnNative.nativeInit()
                promise.resolve(null)
            } catch (t: Throwable) {
                promise.reject("SYNTHESIS_FAILED", t.message, t)
            }
        }
    }

    override fun sayBase64(text: String, seed: Double, speed: Double, promise: Promise) {
        if (text.isBlank()) {
            promise.reject("EMPTY_TEXT", "Text must not be empty or whitespace.")
            return
        }
        KantiRnNative.worker.execute {
            try {
                promise.resolve(KantiRnNative.sayBase64(text, seedOf(seed), speed.toFloat()))
            } catch (t: Throwable) {
                promise.reject("SYNTHESIS_FAILED", t.message, t)
            }
        }
    }

    override fun streamBase64(text: String, seed: Double, speed: Double, promise: Promise) {
        if (text.isBlank()) {
            promise.reject("EMPTY_TEXT", "Text must not be empty or whitespace.")
            return
        }
        KantiRnNative.worker.execute {
            try {
                val ctx = reactApplicationContext
                val emitter = if (ctx.hasActiveReactInstance()) {
                    ctx.getJSModule(DeviceEventManagerModule.RCTDeviceEventEmitter::class.java)
                } else {
                    null
                }
                val total = KantiRnNative.streamBase64(text, seedOf(seed), speed.toFloat()) { chunkB64 ->
                    if (emitter != null) {
                        val payload = Arguments.createMap().apply {
                            putString("pcmBase64", chunkB64)
                        }
                        emitter.emit("onKantiChunk", payload)
                    }
                }
                promise.resolve(total)
            } catch (t: Throwable) {
                promise.reject("SYNTHESIS_FAILED", t.message, t)
            }
        }
    }

    override fun addListener(eventName: String) {
        // Required for React Native NativeEventEmitter
    }

    override fun removeListeners(count: Double) {
        // Required for React Native NativeEventEmitter
    }

    override fun speak(text: String, seed: Double, speed: Double, promise: Promise) {
        if (text.isBlank()) {
            promise.reject("EMPTY_TEXT", "Text must not be empty or whitespace.")
            return
        }
        KantiRnNative.worker.execute {
            try {
                KantiRnNative.speakBlocking(text, seedOf(seed), speed.toFloat(), reactApplicationContext)
                promise.resolve(null)
            } catch (t: Throwable) {
                promise.reject("AUDIO_ERROR", t.message, t)
            }
        }
    }

    override fun stop(promise: Promise) {
        KantiRnNative.stopPlayback()
        promise.resolve(null)
    }
}
