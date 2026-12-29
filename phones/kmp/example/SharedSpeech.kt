package com.kantiai.kmp.example

import com.kantiai.kmp.KantiTts

suspend fun announceReady() {
    val wav = KantiTts.sayWav("Your coffee is ready.")
    println("WAV size: ${wav.size} bytes at ${KantiTts.SAMPLE_RATE} Hz")
    KantiTts.speak("Your coffee is ready.")
}
