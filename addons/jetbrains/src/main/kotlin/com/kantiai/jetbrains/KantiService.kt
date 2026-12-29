package com.kantiai.jetbrains

import com.intellij.openapi.Disposable
import com.intellij.openapi.application.ApplicationManager
import com.intellij.openapi.components.PersistentStateComponent
import com.intellij.openapi.components.State
import com.intellij.openapi.components.Storage

@State(name = "KantiTinySettings", storages = [Storage("kantiTiny.xml")])
class KantiSettings : PersistentStateComponent<KantiSettings.State> {
    data class State(
        var announceRuns: Boolean = true,
        var minDurationSeconds: Int = 5,
        var seed: Int = KantiNative.DEFAULT_SEED,
        var maxCharacters: Int = 12000
    )

    private var state = State()

    override fun getState(): State = state

    override fun loadState(state: State) {
        this.state = state
    }

    companion object {
        fun getInstance(): KantiSettings =
            ApplicationManager.getApplication().getService(KantiSettings::class.java)
    }
}

class KantiService : Disposable {
    val sampleRate: Int = KantiNative.SAMPLE_RATE
    private val player = KantiAudioPlayer()

    fun say(text: String, seed: Int = KantiSettings.getInstance().state.seed): ShortArray =
        KantiNative.say(text, seed)

    fun sayWav(text: String, seed: Int = KantiSettings.getInstance().state.seed): ByteArray =
        KantiNative.sayWav(text, seed)

    fun stream(text: String, seed: Int = KantiSettings.getInstance().state.seed, onSamples: KantiSampleSink): Int =
        KantiNative.stream(text, seed, onSamples)

    fun speak(text: String) {
        val st = KantiSettings.getInstance().state
        val trimmed = text.trim().take(st.maxCharacters)
        if (trimmed.isEmpty()) throw KantiEmptyTextException()
        player.speakAsync(trimmed, st.seed)
    }

    fun stop() {
        player.stop()
    }

    override fun dispose() {
        player.dispose()
    }

    companion object {
        fun getInstance(): KantiService =
            ApplicationManager.getApplication().getService(KantiService::class.java)
    }
}
