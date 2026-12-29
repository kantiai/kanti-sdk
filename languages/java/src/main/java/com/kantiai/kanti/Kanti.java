package com.kantiai.kanti;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.concurrent.CompletableFuture;
import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.AudioSystem;
import javax.sound.sampled.DataLine;
import javax.sound.sampled.SourceDataLine;

/**
 * Kanti Tiny English text-to-speech (24 kHz mono 16-bit PCM) for Java 8+ via JNI.
 */
public final class Kanti {
    public static final int SAMPLE_RATE = 24000;
    public static final int DEFAULT_SEED = 0x5EED1234;

    private static volatile boolean loaded = false;

    private Kanti() {}

    public static synchronized void loadLibrary() {
        if (loaded) return;
        String override = System.getProperty("kanti.library.path");
        if (override != null && !override.isEmpty()) {
            System.load(override);
        } else {
            System.loadLibrary("kanti_jni");
        }
        nativeInit();
        loaded = true;
    }

    private static void ensureLoaded() {
        if (!loaded) loadLibrary();
    }

    public static String version() {
        ensureLoaded();
        return nativeVersion();
    }

    public static short[] say(String text) {
        return say(text, DEFAULT_SEED);
    }

    public static short[] say(String text, int seed) {
        ensureLoaded();
        if (text == null) {
            throw new KantiException(KantiException.ERR_INVALID_ARG, "text must not be null");
        }
        if (text.trim().isEmpty()) {
            throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        }
        return nativeSay(text, seed);
    }

    public static byte[] wav(String text) {
        return wav(text, DEFAULT_SEED);
    }

    public static byte[] wav(String text, int seed) {
        ensureLoaded();
        if (text == null) {
            throw new KantiException(KantiException.ERR_INVALID_ARG, "text must not be null");
        }
        if (text.trim().isEmpty()) {
            throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        }
        return nativeWav(text, seed);
    }

    public static int stream(String text, SampleConsumer onSamples) {
        return stream(text, DEFAULT_SEED, onSamples);
    }

    public static int stream(String text, int seed, SampleConsumer onSamples) {
        ensureLoaded();
        if (text == null || onSamples == null) {
            throw new KantiException(KantiException.ERR_INVALID_ARG, "text and callback must not be null");
        }
        if (text.trim().isEmpty()) {
            throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        }
        return nativeStream(text, seed, onSamples);
    }

    public static void wavToFile(String text, Path output) throws IOException {
        wavToFile(text, DEFAULT_SEED, output);
    }

    public static void wavToFile(String text, int seed, Path output) throws IOException {
        byte[] bytes = wav(text, seed);
        Path part = output.resolveSibling(output.getFileName().toString() + ".part");
        Files.write(part, bytes);
        Files.move(part, output, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
    }

    public static CompletableFuture<short[]> sayAsync(String text) {
        return sayAsync(text, DEFAULT_SEED);
    }

    public static CompletableFuture<short[]> sayAsync(String text, int seed) {
        return CompletableFuture.supplyAsync(() -> say(text, seed));
    }

    public static CompletableFuture<Void> speakAsync(String text) {
        return speakAsync(text, DEFAULT_SEED);
    }

    public static CompletableFuture<Void> speakAsync(String text, int seed) {
        return CompletableFuture.runAsync(() -> {
            short[] samples = say(text, seed);
            byte[] pcm = new byte[samples.length * 2];
            for (int i = 0; i < samples.length; i++) {
                pcm[i * 2] = (byte) (samples[i] & 0xFF);
                pcm[i * 2 + 1] = (byte) ((samples[i] >>> 8) & 0xFF);
            }
            AudioFormat fmt = new AudioFormat(SAMPLE_RATE, 16, 1, true, false);
            DataLine.Info info = new DataLine.Info(SourceDataLine.class, fmt);
            try (SourceDataLine line = (SourceDataLine) AudioSystem.getLine(info)) {
                line.open(fmt);
                line.start();
                line.write(pcm, 0, pcm.length);
                line.drain();
            } catch (Exception e) {
                throw new KantiException(KantiException.ERR_IO, "audio playback failed: " + e.getMessage());
            }
        });
    }

    private static native String nativeVersion();
    private static native int nativeInit();
    private static native short[] nativeSay(String text, int seed);
    private static native byte[] nativeWav(String text, int seed);
    private static native int nativeStream(String text, int seed, SampleConsumer consumer);
}
