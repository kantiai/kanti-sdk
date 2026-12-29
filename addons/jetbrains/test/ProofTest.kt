package com.kantiai.jetbrains

import java.nio.file.Files
import java.nio.file.Path

private fun fnv1a(pcm: ShortArray): Long {
    var sum = 2166136261L
    for (s in pcm) {
        val v = s.toInt() and 0xFFFF
        sum = ((sum xor (v and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
        sum = ((sum xor (v ushr 8).toLong()) * 16777619L) and 0xFFFFFFFFL
    }
    return sum
}

fun main(args: Array<String>) {
    require(args.size == 2) { "Usage: ProofTestKt <sentences.txt> <expected.txt>" }
    val sentences = Files.readAllLines(Path.of(args[0])).filter { it.isNotEmpty() }
    val expected = Files.readAllLines(Path.of(args[1])).filter { it.isNotEmpty() }
    require(sentences.size == 50 && expected.size == 50) { "Expected 50 sentences" }

    // Verify formatting helpers
    check(KantiFormatter.formatRunAnnouncement("Gradle: test", 0, 14.0) == "Gradle test finished in 14 seconds.")
    check(KantiFormatter.formatRunAnnouncement("pytest", 2, 65.0) == "pytest failed with exit code 2 after 1 minute 5 seconds.")
    check(KantiFormatter.formatErrorLine(42, "ERROR", "Unresolved reference: foo") == "Line 42, error: Unresolved reference: foo")

    // Verify empty text raises typed KantiEmptyTextException
    var threwEmpty = false
    try {
        KantiNative.say("   \t ")
    } catch (_: KantiEmptyTextException) {
        threwEmpty = true
    }
    check(threwEmpty) { "Expected KantiEmptyTextException on blank text" }

    // Verify all 50 reference sentences sample for sample
    for (i in sentences.indices) {
        val pcm = KantiNative.say(sentences[i])
        val got = "${i + 1} ${pcm.size} ${fnv1a(pcm)}"
        check(got == expected[i]) { "Sentence ${i + 1} mismatch: got '$got', expected '${expected[i]}'" }
    }

    // Verify WAV output and streaming
    val wav = KantiNative.sayWav(sentences[12])
    check(wav.size > 44 && wav[0] == 'R'.code.toByte() && wav[1] == 'I'.code.toByte())
    var streamed = 0
    KantiNative.stream(sentences[12]) { chunk ->
        streamed += chunk.size
        true
    }
    check(streamed == 47232) { "Expected 47232 streamed samples, got $streamed" }

    println("PASS jetbrains: 50 of 50 sentences match, sample for sample")
}
