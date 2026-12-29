package com.kantiai.processing;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import javax.sound.sampled.AudioFormat;
import javax.sound.sampled.AudioSystem;
import javax.sound.sampled.DataLine;
import javax.sound.sampled.SourceDataLine;

public class KantiTTS {
    public static final int SAMPLE_RATE = 24000;
    public static final int DEFAULT_SEED = 0x5EED1234;

    private static volatile boolean loaded = false;
    private final ExecutorService worker = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "kanti-processing");
        t.setDaemon(true);
        return t;
    });

    public KantiTTS() {
        ensureLoaded();
    }

    public KantiTTS(Object parent) {
        ensureLoaded();
        if (parent != null) {
            try {
                parent.getClass()
                    .getMethod("registerMethod", String.class, Object.class)
                    .invoke(parent, "dispose", this);
            } catch (Exception ignored) {
            }
        }
    }

    public static synchronized void ensureLoaded() {
        if (loaded) return;
        String explicit = System.getProperty("kanti.processing.jni");
        if (explicit != null && !explicit.isEmpty()) {
            System.load(explicit);
        } else {
            String os = System.getProperty("os.name", "").toLowerCase();
            String arch = System.getProperty("os.arch", "").toLowerCase();
            String plat = os.contains("mac")
                ? (arch.contains("aarch64") || arch.contains("arm64") ? "macos-aarch64" : "macos-x86_64")
                : (os.contains("win") ? "windows-amd64"
                    : (arch.contains("aarch64") || arch.contains("arm64") ? "linux-aarch64" : "linux-amd64"));
            String libName = System.mapLibraryName("kanti_processing_jni");
            java.io.File bundled = null;
            try {
                java.net.URL loc = KantiTTS.class.getProtectionDomain().getCodeSource().getLocation();
                if (loc != null) {
                    java.io.File dir = new java.io.File(loc.toURI()).getParentFile();
                    java.io.File[] cands = new java.io.File[] {
                        new java.io.File(dir, plat + "/" + libName),
                        new java.io.File(dir, libName),
                    };
                    for (java.io.File c : cands) {
                        if (c.isFile()) { bundled = c; break; }
                    }
                }
            } catch (Exception ignored) {
            }
            if (bundled != null) {
                System.load(bundled.getAbsolutePath());
            } else {
                System.loadLibrary("kanti_processing_jni");
            }
        }
        nativeInit();
        loaded = true;
    }

    public short[] say(String text) {
        return say(text, DEFAULT_SEED);
    }

    public short[] say(String text, int seed) {
        if (text == null || text.trim().isEmpty()) {
            throw new KantiEmptyTextException("Text to speak must not be empty.");
        }
        ensureLoaded();
        return nativeSay(text, seed);
    }

    public float[] sayFloats(String text) {
        return sayFloats(text, DEFAULT_SEED);
    }

    public float[] sayFloats(String text, int seed) {
        short[] pcm = say(text, seed);
        float[] out = new float[pcm.length];
        for (int i = 0; i < pcm.length; i++) {
            out[i] = pcm[i] / 32768.0f;
        }
        return out;
    }

    public byte[] sayWav(String text) {
        return sayWav(text, DEFAULT_SEED);
    }

    public byte[] sayWav(String text, int seed) {
        if (text == null || text.trim().isEmpty()) {
            throw new KantiEmptyTextException("Text to speak must not be empty.");
        }
        ensureLoaded();
        return nativeSayWav(text, seed);
    }

    public void speak(String text) {
        speak(text, DEFAULT_SEED);
    }

    public void speak(String text, int seed) {
        if (text == null || text.trim().isEmpty()) {
            throw new KantiEmptyTextException("Text to speak must not be empty.");
        }
        worker.submit(() -> {
            try {
                short[] pcm = say(text, seed);
                AudioFormat fmt = new AudioFormat(SAMPLE_RATE, 16, 1, true, false);
                SourceDataLine line = (SourceDataLine) AudioSystem.getLine(new DataLine.Info(SourceDataLine.class, fmt));
                line.open(fmt);
                line.start();
                byte[] buf = new byte[pcm.length * 2];
                for (int i = 0; i < pcm.length; i++) {
                    buf[i * 2] = (byte) (pcm[i] & 0xFF);
                    buf[i * 2 + 1] = (byte) ((pcm[i] >>> 8) & 0xFF);
                }
                line.write(buf, 0, buf.length);
                line.drain();
                line.close();
            } catch (Exception ignored) {
            }
        });
    }

    public void dispose() {
        worker.shutdownNow();
    }

    private static native void nativeInit();
    private static native short[] nativeSay(String text, int seed);
    private static native byte[] nativeSayWav(String text, int seed);
}
