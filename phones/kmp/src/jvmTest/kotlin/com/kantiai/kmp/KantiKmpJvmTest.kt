package com.kantiai.kmp

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.runBlocking
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue

class KantiKmpJvmTest {
    private data class ExpectedRow(val index: Int, val samples: Int, val checksum: Long)

    private fun fnv1a(pcm: ShortArray): Long {
        var sum = 2166136261L
        for (sample in pcm) {
            val v = sample.toInt() and 0xFFFF
            sum = ((sum xor (v and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
            sum = ((sum xor ((v ushr 8) and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
        }
        return sum
    }

    private fun loadCorpus(): Pair<List<String>, List<ExpectedRow>> {
        val dir = File(System.getProperty("kanti.test.dir") ?: "../test")
        val sentences = File(dir, "sentences.txt").readLines().filter { it.isNotEmpty() }
        val expected = File(dir, "expected.txt").readLines().filter { it.isNotEmpty() }.map { line ->
            val p = line.trim().split(Regex("\\s+"))
            ExpectedRow(p[0].toInt(), p[1].toInt(), p[2].toLong())
        }
        assertEquals(50, sentences.size)
        assertEquals(50, expected.size)
        return sentences to expected
    }

    @Test
    fun all50SentencesSayAndFlowMatchSampleForSample(): Unit = runBlocking {
        assertEquals(24000, KantiTts.SAMPLE_RATE)
        assertEquals(0x5EED1234, KantiTts.DEFAULT_SEED)
        KantiTts.warmUp()

        val (sentences, expected) = loadCorpus()
        for ((sentence, exp) in sentences.zip(expected)) {
            val pcm = KantiTts.say(sentence)
            assertEquals(exp.samples, pcm.size, "say[${exp.index}] samples")
            assertEquals(exp.checksum, fnv1a(pcm), "say[${exp.index}] checksum")

            val chunks = KantiTts.stream(sentence).toList()
            val total = chunks.sumOf { it.size }
            assertEquals(exp.samples, total, "stream[${exp.index}] samples")
            val merged = ShortArray(total)
            var pos = 0
            for (c in chunks) {
                assertTrue(c.size in 1..192)
                c.copyInto(merged, pos)
                pos += c.size
            }
            assertEquals(exp.checksum, fnv1a(merged), "stream[${exp.index}] checksum")
        }
    }

    @Test
    fun wavEmptyLongAndConcurrency(): Unit = runBlocking {
        val sample = "Good morning, the coffee is ready."
        val pcm = KantiTts.say(sample)
        val wav = KantiTts.sayWav(sample)
        assertEquals(44 + pcm.size * 2, wav.size)
        assertEquals("RIFF", String(wav, 0, 4, Charsets.US_ASCII))
        val bb = ByteBuffer.wrap(wav).order(ByteOrder.LITTLE_ENDIAN)
        assertEquals(24000, bb.getInt(24))
        val decoded = ShortArray(pcm.size) { i -> bb.getShort(44 + i * 2) }
        assertContentEquals(pcm, decoded)

        for (bad in listOf("", " ", "  \t\n")) {
            val ex = assertFailsWith<KantiException> { KantiTts.say(bad) }
            assertEquals(KantiException.ErrorCode.EMPTY_TEXT, ex.code)
        }

        val longText = List(12) { "Hello, welcome to Kanti Tiny on Kotlin Multiplatform." }.joinToString(" ")
        assertTrue(KantiTts.say(longText).size > KantiTts.SAMPLE_RATE * 10)

        val (sentences, expected) = loadCorpus()
        sentences.take(6).zip(expected.take(6)).map { (s, exp) ->
            async {
                val out = KantiTts.say(s)
                assertEquals(exp.samples, out.size)
                assertEquals(exp.checksum, fnv1a(out))
            }
        }.awaitAll()
    }
}
