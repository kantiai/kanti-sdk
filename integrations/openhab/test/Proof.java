package com.kantiai.openhab.internal;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import org.openhab.core.audio.AudioFormat;
import org.openhab.core.voice.tts.TTSException;

/** Speaks the 50 reference sentences through the add-on and compares every sample. */
public final class Proof {
    public static void main(String[] args) throws Exception {
        List<String> sentences = Files.readAllLines(Path.of(args[0], "sentences.txt"));
        List<String> expected = Files.readAllLines(Path.of(args[0], "expected.txt"));
        KantiTTSService service = new KantiTTSService();
        long started = System.nanoTime();
        long samples = 0;
        for (int i = 0; i < sentences.size(); i++) {
            for (AudioFormat format : service.getSupportedFormats()) {
                byte[] data = service.synthesize(sentences.get(i), service.getAvailableVoices().iterator().next(), format)
                        .readAllBytes();
                int from = AudioFormat.CONTAINER_WAVE.equals(format.getContainer()) ? 44 : 0;
                int sum = 0x811C9DC5;
                for (int at = from; at < data.length; at++) {
                    sum = (sum ^ (data[at] & 0xFF)) * 16777619;
                }
                long count = (data.length - from) / 2;
                String got = (i + 1) + " " + count + " " + Integer.toUnsignedString(sum);
                check(got.equals(expected.get(i)), "sentence " + got + ", expected " + expected.get(i));
                samples += count;
            }
        }
        double seconds = (System.nanoTime() - started) / 1e9;
        try {
            service.synthesize("  ", service.getAvailableVoices().iterator().next(), AudioFormat.WAV);
            check(false, "blank text must be refused");
        } catch (TTSException e) {
            check(e.getMessage().contains("empty"), e.getMessage());
        }
        System.out.printf("%d/%d sentences are exact, %.0f times faster than real time%n", sentences.size(),
                expected.size(), samples / 24000.0 / seconds);
    }

    private static void check(boolean good, String message) {
        if (!good) {
            throw new AssertionError(message);
        }
    }
}
