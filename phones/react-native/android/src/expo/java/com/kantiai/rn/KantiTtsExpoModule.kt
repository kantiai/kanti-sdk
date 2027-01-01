package com.kantiai.rn

import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition

class KantiTtsExpoModule : Module() {
    override fun definition() = ModuleDefinition {
        Name("KantiTts")
        Events("onKantiChunk")

        Constants(
            "sampleRate" to 24000,
            "defaultSeed" to 0x5EED1234
        )

        AsyncFunction("warmUp") {
            KantiRnNative.nativeInit()
        }

        AsyncFunction("sayBase64") { text: String, seed: Int, speed: Double ->
            if (text.isBlank()) {
                throw IllegalArgumentException("Text must not be empty or whitespace.")
            }
            KantiRnNative.sayBase64(text, seed, speed.toFloat())
        }

        AsyncFunction("streamBase64") { text: String, seed: Int, speed: Double ->
            if (text.isBlank()) {
                throw IllegalArgumentException("Text must not be empty or whitespace.")
            }
            KantiRnNative.streamBase64(text, seed, speed.toFloat()) { chunkB64 ->
                sendEvent("onKantiChunk", mapOf("pcmBase64" to chunkB64))
            }
        }

        AsyncFunction("speak") { text: String, seed: Int, speed: Double ->
            if (text.isBlank()) {
                throw IllegalArgumentException("Text must not be empty or whitespace.")
            }
            KantiRnNative.speakBlocking(text, seed, speed.toFloat(), appContext.reactContext)
        }

        AsyncFunction("stop") {
            KantiRnNative.stopPlayback()
        }
    }
}
