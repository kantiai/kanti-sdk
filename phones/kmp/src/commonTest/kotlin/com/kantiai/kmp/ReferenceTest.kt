package com.kantiai.kmp

import kotlinx.coroutines.runBlocking
import kotlin.test.Test
import kotlin.test.assertEquals

class ReferenceTest {
    @Test
    fun all50SentencesMatchSampleForSample() = runBlocking {
        assertEquals(50, sentences.size)
        val spoken = sentences.mapIndexed { i, text ->
            val pcm = KantiTts.say(text)
            var sum = 2166136261u
            for (sample in pcm) {
                val v = sample.toInt() and 0xFFFF
                sum = (sum xor (v and 0xFF).toUInt()) * 16777619u
                sum = (sum xor (v ushr 8).toUInt()) * 16777619u
            }
            "${i + 1} ${pcm.size} $sum"
        }
        assertEquals(expected, spoken)
    }
}
