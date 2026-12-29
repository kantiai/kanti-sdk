package com.kantiai.tts

import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Encodes 24 kHz mono 16-bit PCM into a standard little-endian RIFF/WAVE byte array.
 */
object KantiWav {
    fun encode(pcm: ShortArray, sampleRate: Int = KantiTts.SAMPLE_RATE): ByteArray {
        val dataBytes = pcm.size * 2
        val buf = ByteBuffer.allocate(44 + dataBytes).order(ByteOrder.LITTLE_ENDIAN)
        buf.put("RIFF".toByteArray(Charsets.US_ASCII))
        buf.putInt(36 + dataBytes)
        buf.put("WAVEfmt ".toByteArray(Charsets.US_ASCII))
        buf.putInt(16)
        buf.putShort(1) // PCM
        buf.putShort(1) // mono
        buf.putInt(sampleRate)
        buf.putInt(sampleRate * 2) // byte rate
        buf.putShort(2) // block align
        buf.putShort(16) // bits per sample
        buf.put("data".toByteArray(Charsets.US_ASCII))
        buf.putInt(dataBytes)
        for (sample in pcm) {
            buf.putShort(sample)
        }
        return buf.array()
    }
}
