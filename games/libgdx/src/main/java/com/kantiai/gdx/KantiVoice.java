package com.kantiai.gdx;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.audio.Sound;
import com.badlogic.gdx.files.FileHandleStream;
import com.badlogic.gdx.utils.Disposable;
import com.badlogic.gdx.utils.TimeUtils;
import com.kantiai.kanti.Kanti;

import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;

/**
 * One talking character. The voice is made on its own thread, offline.
 * Call {@link #update()} once per frame from render().
 */
public class KantiVoice implements Disposable {
    private static final int WINDOW = Kanti.SAMPLE_RATE / 50;

    private float volume = 1, pitch = 1, pan = 0, loudness;
    private Runnable onEnd;
    private CompletableFuture<byte[]> pending;
    private Sound sound;
    private byte[] wav;
    private long id, start;

    /** Say a line. It replaces the line that is playing. Blank text throws IllegalArgumentException. */
    public void speak(String text) {
        speak(text, Kanti.DEFAULT_SEED);
    }

    /** Another seed gives the same line a slightly different reading. */
    public void speak(final String text, final int seed) {
        if (text == null || text.trim().isEmpty() || text.indexOf('\0') >= 0)
            throw new IllegalArgumentException("Enter some English text.");
        stop();
        pending = CompletableFuture.supplyAsync(() -> Kanti.wav(text, seed));
    }

    /** Starts a finished line and follows it. Returns the loudness from 0 to 1, for a mouth. */
    public float update() {
        if (pending != null && pending.isDone()) {
            CompletableFuture<byte[]> done = pending;
            pending = null;
            try {
                wav = done.join();
            } catch (CompletionException e) {
                throw e.getCause() instanceof RuntimeException ? (RuntimeException) e.getCause() : e;
            }
            sound = Gdx.audio.newSound(new Memory(wav));
            id = sound.play(volume, pitch, pan);
            start = TimeUtils.nanoTime();
        }
        if (wav != null) {
            int count = (wav.length - 44) / 2;
            long from = (long) (TimeUtils.timeSinceNanos(start) / 1e9 * pitch * Kanti.SAMPLE_RATE);
            if (from < count) {
                loudness = level((int) from, (int) Math.min(from + WINDOW, count));
            } else {
                stop();
                if (onEnd != null) onEnd.run();
            }
        }
        return loudness;
    }

    private float level(int from, int to) {
        double sum = 0;
        for (int i = from; i < to; i++) {
            int v = (short) ((wav[44 + 2 * i] & 255) | wav[45 + 2 * i] << 8);
            sum += v * v;
        }
        return (float) Math.min(1, 6 * Math.sqrt(sum / (to - from)) / 32768);
    }

    public float getLoudness() {
        return loudness;
    }

    /** True from speak() until the line has ended. */
    public boolean isSpeaking() {
        return pending != null || wav != null;
    }

    public void stop() {
        pending = null;
        wav = null;
        loudness = 0;
        if (sound != null) {
            sound.stop();
            sound.dispose();
            sound = null;
        }
    }

    /** From 0 to 1. Also changes the line that is playing. */
    public void setVolume(float volume) {
        this.volume = volume;
        if (sound != null) sound.setVolume(id, volume);
    }

    /** From -1 (left) to 1 (right). Also changes the line that is playing. */
    public void setPan(float pan) {
        this.pan = pan;
        if (sound != null) sound.setPan(id, pan, volume);
    }

    /** From 0.5 to 2, for the next line. Lower makes a big creature, higher a small one. */
    public void setPitch(float pitch) {
        if (sound == null) this.pitch = pitch;
        else throw new IllegalStateException("Set the pitch between two lines.");
    }

    /** Runs from update() when a line has played to its end. */
    public void setOnEnd(Runnable onEnd) {
        this.onEnd = onEnd;
    }

    @Override
    public void dispose() {
        stop();
    }

    private static final class Memory extends FileHandleStream {
        private final byte[] bytes;

        Memory(byte[] bytes) {
            super("kanti.wav");
            this.bytes = bytes;
        }

        @Override
        public InputStream read() {
            return new ByteArrayInputStream(bytes);
        }

        @Override
        public long length() {
            return bytes.length;
        }
    }
}
