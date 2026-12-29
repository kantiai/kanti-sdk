package com.kantiai.rn

import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReactContextBaseJavaModule
import com.facebook.react.bridge.ReactMethod
import com.facebook.react.modules.core.DeviceEventManagerModule

class KantiTtsModule(reactContext: ReactApplicationContext) :
    ReactContextBaseJavaModule(reactContext) {

    companion object {
        const val NAME = "KantiTts"
    }

    override fun getName(): String = NAME

    override fun getConstants(): Map<String, Any> = mapOf(
        "sampleRate" to 24000,
        "defaultSeed" to 0x5EED1234
    )

    fun getLastPlaybackStats(): KantiRnPlaybackStats = KantiRnNative.lastStats

    @ReactMethod
    fun warmUp(promise: Promise) {
        KantiRnNative.worker.execute {
            try {
                KantiRnNative.nativeInit()
                promise.resolve(null)
            } catch (t: Throwable) {
                promise.reject("SYNTHESIS_FAILED", t.message, t)
            }
        }
    }

    @ReactMethod
    fun sayBase64(text: String, seed: Int, promise: Promise) {
        if (text.isBlank()) {
            promise.reject("EMPTY_TEXT", "Text must not be empty or whitespace.")
            return
        }
        KantiRnNative.worker.execute {
            try {
                promise.resolve(KantiRnNative.sayBase64(text, seed))
            } catch (t: Throwable) {
                promise.reject("SYNTHESIS_FAILED", t.message, t)
            }
        }
    }

    @ReactMethod
    fun streamBase64(text: String, seed: Int, promise: Promise) {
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
                val total = KantiRnNative.streamBase64(text, seed) { chunkB64 ->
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

    @ReactMethod
    fun addListener(eventName: String) {
        // Required for React Native NativeEventEmitter
    }

    @ReactMethod
    fun removeListeners(count: Int) {
        // Required for React Native NativeEventEmitter
    }

    @ReactMethod
    fun speak(text: String, seed: Int, promise: Promise) {
        if (text.isBlank()) {
            promise.reject("EMPTY_TEXT", "Text must not be empty or whitespace.")
            return
        }
        KantiRnNative.worker.execute {
            try {
                KantiRnNative.speakBlocking(text, seed, reactApplicationContext)
                promise.resolve(null)
            } catch (t: Throwable) {
                promise.reject("AUDIO_ERROR", t.message, t)
            }
        }
    }

    @ReactMethod
    fun stop(promise: Promise) {
        KantiRnNative.stopPlayback()
        promise.resolve(null)
    }
}
