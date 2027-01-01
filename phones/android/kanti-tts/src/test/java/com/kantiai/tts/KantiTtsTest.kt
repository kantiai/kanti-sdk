package com.kantiai.tts

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

class KantiTtsTest {
    private data class ExpectedRow(val index: Int, val samples: Int, val checksum: Long)

    private fun fnv1a(pcm: ShortArray): Long {
        var sum: Long = 2166136261L
        for (sample in pcm) {
            val v = sample.toInt() and 0xFFFF
            sum = ((sum xor (v and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
            sum = ((sum xor ((v ushr 8) and 0xFF).toLong()) * 16777619L) and 0xFFFFFFFFL
        }
        return sum
    }

    private fun testDir(): File {
        val prop = System.getProperty("kanti.test.dir")
        if (!prop.isNullOrBlank()) {
            return File(prop)
        }
        val candidates = listOf(
            File("../../test"),
            File("../test"),
            File("test")
        )
        return candidates.first { File(it, "sentences.txt").exists() }
    }

    private fun loadCorpus(): Pair<List<String>, List<ExpectedRow>> {
        val dir = testDir()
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
    fun constantsMatchContract() {
        assertEquals(24000, KantiTts.SAMPLE_RATE)
        assertEquals(0x5EED1234, KantiTts.DEFAULT_SEED)
    }

    @Test
    fun all50SentencesSayMatchSampleForSample(): Unit = runBlocking {
        val (sentences, expected) = loadCorpus()
        for ((sentence, exp) in sentences.zip(expected)) {
            val pcm = KantiTts.say(sentence)
            assertEquals("Sentence ${exp.index} count", exp.samples, pcm.size)
            assertEquals("Sentence ${exp.index} checksum", exp.checksum, fnv1a(pcm))
        }
    }

    @Test
    fun all50SentencesFlowStreamMatchSampleForSample(): Unit = runBlocking {
        val (sentences, expected) = loadCorpus()
        for ((sentence, exp) in sentences.zip(expected)) {
            val chunks = KantiTts.stream(sentence).toList()
            assertTrue("Sentence ${exp.index} emitted chunks", chunks.isNotEmpty())
            val total = chunks.sumOf { it.size }
            assertEquals("Stream sentence ${exp.index} count", exp.samples, total)
            val merged = ShortArray(total)
            var pos = 0
            for (c in chunks) {
                assertTrue(c.size in 1..192)
                System.arraycopy(c, 0, merged, pos, c.size)
                pos += c.size
            }
            assertEquals("Stream sentence ${exp.index} checksum", exp.checksum, fnv1a(merged))
        }
    }

    @Test
    fun speakingSpeedMatchesEngine(): Unit = runBlocking {
        val (sentences, expected) = loadCorpus()
        val rows = File(testDir(), "../../test/speed.txt").readLines().map { it.split(" ") }
        assertEquals(50, rows.size)
        for ((line, speed, samples, checksum) in rows) {
            val text = sentences[line.toInt() - 1]
            val pcm = KantiTts.say(text, speed = speed.toFloat())
            assertEquals("Line $line at $speed", samples.toInt(), pcm.size)
            assertEquals("Line $line at $speed", checksum.toLong(), fnv1a(pcm))
            assertEquals(samples.toInt(), KantiTts.stream(text, speed.toFloat()).toList().sumOf { it.size })
            assertEquals(samples.toInt(), KantiTts.stream(text, speed = speed.toFloat()) { _ -> })
        }
        assertArrayEquals(KantiTts.say(sentences[0], 2f), KantiTts.say(sentences[0], 9f))
        assertArrayEquals(KantiTts.say(sentences[0], 0.5f), KantiTts.say(sentences[0], 0f))
        assertEquals(44 + 2 * KantiTts.say(sentences[0], 1.5f).size, KantiTts.sayWav(sentences[0], 1.5f).size)
        assertEquals(expected[0].checksum, fnv1a(KantiTts.say(sentences[0], 1f)))
        assertEquals(expected[0].checksum, fnv1a(KantiTts.say(sentences[0])))
    }

    @Test
    fun sayWavMatchesPcmAndHeader(): Unit = runBlocking {
        val text = "Good morning, the coffee is ready."
        val pcm = KantiTts.say(text)
        val wav = KantiTts.sayWav(text)

        assertEquals(44 + pcm.size * 2, wav.size)
        assertEquals("RIFF", String(wav, 0, 4, Charsets.US_ASCII))
        assertEquals("WAVE", String(wav, 8, 4, Charsets.US_ASCII))

        val bb = ByteBuffer.wrap(wav).order(ByteOrder.LITTLE_ENDIAN)
        assertEquals(KantiTts.SAMPLE_RATE, bb.getInt(24))
        assertEquals(1.toShort(), bb.getShort(22))
        assertEquals(16.toShort(), bb.getShort(34))

        val decoded = ShortArray(pcm.size)
        for (i in pcm.indices) {
            decoded[i] = bb.getShort(44 + i * 2)
        }
        assertArrayEquals(pcm, decoded)
    }

    @Test
    fun emptyAndWhitespaceRejectedWithTypedError(): Unit = runBlocking {
        for (bad in listOf("", " ", "   \t\n ")) {
            try {
                KantiTts.say(bad)
                fail("Expected KantiException for say('$bad')")
            } catch (e: KantiException) {
                assertEquals(KantiException.ErrorCode.EMPTY_TEXT, e.code)
            }
            try {
                KantiTts.stream(bad).toList()
                fail("Expected KantiException for stream('$bad')")
            } catch (e: KantiException) {
                assertEquals(KantiException.ErrorCode.EMPTY_TEXT, e.code)
            }
        }
    }

    @Test
    fun longTextAllowedAndConcurrentCallsSerialized(): Unit = runBlocking {
        val longText = List(12) { "Hello, welcome to Kanti Tiny on Android." }.joinToString(" ")
        val longPcm = KantiTts.say(longText)
        assertTrue(longPcm.size > KantiTts.SAMPLE_RATE * 10)
        // Over the 1,023 phonemes of one engine call: spoken to its end, as in npm and Python
        val longer = KantiTts.say(List(40) { "The boat left the harbour at noon and the wind was calm." }.joinToString(" "))
        assertEquals(2636160, longer.size)
        assertEquals(466356988L, fnv1a(longer))

        val (sentences, expected) = loadCorpus()
        val tasks = sentences.take(6).zip(expected.take(6)).map { (s, exp) ->
            async {
                val pcm = KantiTts.say(s)
                assertEquals(exp.samples, pcm.size)
                assertEquals(exp.checksum, fnv1a(pcm))
            }
        }
        tasks.awaitAll()
    }
}
