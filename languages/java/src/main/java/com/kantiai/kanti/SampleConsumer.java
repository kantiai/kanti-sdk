package com.kantiai.kanti;

@FunctionalInterface
public interface SampleConsumer {
    /**
     * Receives up to 192 mono 16-bit PCM samples at 24 kHz.
     * Return true to continue synthesis, or false to abort early.
     */
    boolean onSamples(short[] pcm);
}
