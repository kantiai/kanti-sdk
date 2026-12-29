package com.kantiai.jetbrains

import java.nio.file.Files
import java.nio.file.Path

fun main() {
    val wav = KantiNative.sayWav("All 50 tests passed.")
    val out = Path.of("kanti-jetbrains-demo.wav")
    Files.write(out, wav)
    println("Wrote $out (${wav.size} bytes, ${KantiNative.SAMPLE_RATE} Hz)")
}
