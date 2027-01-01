package com.kantiai.capacitor;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioFocusRequest;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;
import android.util.Base64;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicLong;
import java.util.concurrent.atomic.AtomicReference;

@CapacitorPlugin(name = "KantiTts")
public class KantiTtsPlugin extends Plugin {
    public static final int DEFAULT_SEED = 0x5EED1234;
    public static final int SAMPLE_RATE = 24000;

    public static final class PlaybackStats {
        public final long framesWritten;
        public final int playbackHeadPosition;
        public final boolean audioFocusGranted;
        public final boolean stoppedEarly;

        PlaybackStats(long framesWritten, int playbackHeadPosition, boolean audioFocusGranted, boolean stoppedEarly) {
            this.framesWritten = framesWritten;
            this.playbackHeadPosition = playbackHeadPosition;
            this.audioFocusGranted = audioFocusGranted;
            this.stoppedEarly = stoppedEarly;
        }
    }

    private static final class PlaybackSession {
        final AudioTrack track;
        final AudioManager audioManager;
        final Object focusRequest;
        final AudioManager.OnAudioFocusChangeListener focusListener;
        final boolean audioFocusGranted;
        final AtomicBoolean cancelled = new AtomicBoolean(false);
        final AtomicBoolean released = new AtomicBoolean(false);
        final AtomicLong framesWritten = new AtomicLong(0L);
        final Object stateLock = new Object();

        PlaybackSession(
            AudioTrack track,
            AudioManager audioManager,
            Object focusRequest,
            AudioManager.OnAudioFocusChangeListener focusListener,
            boolean audioFocusGranted
        ) {
            this.track = track;
            this.audioManager = audioManager;
            this.focusRequest = focusRequest;
            this.focusListener = focusListener;
            this.audioFocusGranted = audioFocusGranted;
        }
    }

    private final ExecutorService worker = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "kanti-capacitor-worker");
        t.setDaemon(true);
        return t;
    });
    private final AtomicReference<PlaybackSession> activeSession = new AtomicReference<>(null);
    private volatile PlaybackStats lastStats = new PlaybackStats(0L, 0, false, false);

    public PlaybackStats getLastPlaybackStats() {
        return lastStats;
    }

    @PluginMethod
    public void warmUp(PluginCall call) {
        worker.execute(() -> {
            KantiCapNative.nativeInit();
            call.resolve();
        });
    }

    @PluginMethod
    public void sayBase64(PluginCall call) {
        String text = call.getString("text");
        if (text == null || text.trim().isEmpty()) {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT");
            return;
        }
        int seed = seedOf(call);
        float speed = (float) call.getData().optDouble("speed", 1);
        worker.execute(() -> {
            byte[] bytes = KantiCapNative.nativeSayBytes(text, seed, speed);
            if (bytes == null) {
                call.reject("Kanti Tiny produced no speech.", "SYNTHESIS_FAILED");
                return;
            }
            JSObject ret = new JSObject();
            ret.put("pcmBase64", Base64.encodeToString(bytes, Base64.NO_WRAP));
            call.resolve(ret);
        });
    }

    @PluginMethod
    public void streamBase64(PluginCall call) {
        String text = call.getString("text");
        if (text == null || text.trim().isEmpty()) {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT");
            return;
        }
        int seed = seedOf(call);
        float speed = (float) call.getData().optDouble("speed", 1);
        worker.execute(() -> {
            int total = KantiCapNative.nativeStreamBytes(text, seed, speed, chunkBytes -> {
                JSObject ev = new JSObject();
                ev.put("pcmBase64", Base64.encodeToString(chunkBytes, Base64.NO_WRAP));
                notifyListeners("kantiChunk", ev);
            });
            if (total <= 0) {
                call.reject("Kanti Tiny produced no speech.", "SYNTHESIS_FAILED");
                return;
            }
            JSObject ret = new JSObject();
            ret.put("samples", total);
            call.resolve(ret);
        });
    }

    @PluginMethod
    public void speak(PluginCall call) {
        String text = call.getString("text");
        if (text == null || text.trim().isEmpty()) {
            call.reject("Text must not be empty or whitespace.", "EMPTY_TEXT");
            return;
        }
        int seed = seedOf(call);
        float speed = (float) call.getData().optDouble("speed", 1);
        worker.execute(() -> {
            try {
                speakBlocking(text, seed, speed, getContext());
                call.resolve();
            } catch (Throwable t) {
                call.reject(t.getMessage() != null ? t.getMessage() : "Audio playback failed.", "AUDIO_ERROR");
            }
        });
    }

    @PluginMethod
    public void stop(PluginCall call) {
        stopPlayback();
        call.resolve();
    }

    // Seeds above 2147483647 arrive as a Long, which getInt() would replace with the default.
    private static int seedOf(PluginCall call) {
        return (int) call.getData().optLong("seed", DEFAULT_SEED);
    }

    public void speakBlocking(String text, int seed, float speed, Context context) {
        stopPlayback();
        int minBuf = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        );
        if (minBuf <= 0) {
            throw new IllegalStateException("AudioTrack rejected 24 kHz mono 16-bit format (code " + minBuf + ").");
        }
        int bufferSize = Math.max(minBuf * 2, 9600);
        AudioAttributes attrs = new AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build();
        AudioFormat format = new AudioFormat.Builder()
            .setSampleRate(SAMPLE_RATE)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build();
        AudioTrack track;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            track = new AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setBufferSizeInBytes(bufferSize)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build();
        } else {
            track = new AudioTrack(
                attrs,
                format,
                bufferSize,
                AudioTrack.MODE_STREAM,
                AudioManager.AUDIO_SESSION_ID_GENERATE
            );
        }
        if (track.getState() != AudioTrack.STATE_INITIALIZED) {
            track.release();
            throw new IllegalStateException("AudioTrack failed to initialize.");
        }

        AudioManager audioManager = null;
        Object focusRequest = null;
        AudioManager.OnAudioFocusChangeListener focusListener = null;
        boolean focusGranted = false;
        if (context != null) {
            Object svc = context.getSystemService(Context.AUDIO_SERVICE);
            if (svc instanceof AudioManager) {
                audioManager = (AudioManager) svc;
                focusListener = change -> {
                    if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
                        stopPlayback();
                    }
                };
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    AudioFocusRequest req = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                        .setAudioAttributes(attrs)
                        .setOnAudioFocusChangeListener(focusListener)
                        .build();
                    focusRequest = req;
                    focusGranted = audioManager.requestAudioFocus(req) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
                } else {
                    int res = audioManager.requestAudioFocus(
                        focusListener,
                        AudioManager.STREAM_MUSIC,
                        AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                    );
                    focusGranted = res == AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
                }
            }
        }

        PlaybackSession session = new PlaybackSession(track, audioManager, focusRequest, focusListener, focusGranted);
        activeSession.set(session);
        try {
            track.play();
            int total = KantiCapNative.nativeStreamBytes(text, seed, speed, chunkBytes -> {
                if (session.cancelled.get() || activeSession.get() != session) return;
                int offset = 0;
                int zeroRetries = 0;
                while (offset < chunkBytes.length && !session.cancelled.get() && activeSession.get() == session) {
                    int remaining = chunkBytes.length - offset;
                    int n = (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                        ? track.write(chunkBytes, offset, remaining, AudioTrack.WRITE_BLOCKING)
                        : track.write(chunkBytes, offset, remaining);
                    if (session.cancelled.get() || activeSession.get() != session) break;
                    if (n < 0) break;
                    if (n == 0) {
                        if (++zeroRetries > 200) break;
                        try { Thread.sleep(5L); } catch (InterruptedException ie) { Thread.currentThread().interrupt(); break; }
                        continue;
                    }
                    zeroRetries = 0;
                    session.framesWritten.addAndGet(n / 2L);
                    offset += n;
                }
            });
            if (total <= 0 && !session.cancelled.get()) {
                throw new IllegalStateException("Kanti Tiny produced no speech.");
            }
            if (!session.cancelled.get()) {
                try { track.stop(); } catch (Throwable ignored) {}
                long targetFrames = session.framesWritten.get();
                long deadlineNs = System.nanoTime() + 600_000_000L;
                while (!session.cancelled.get() && System.nanoTime() < deadlineNs) {
                    int head = 0;
                    try { head = track.getPlaybackHeadPosition(); } catch (Throwable ignored) {}
                    if (head >= targetFrames) break;
                    try {
                        Thread.sleep(10L);
                    } catch (InterruptedException ie) {
                        Thread.currentThread().interrupt();
                        break;
                    }
                }
            }
        } finally {
            int headPos = 0;
            try { headPos = track.getPlaybackHeadPosition(); } catch (Throwable ignored) {}
            lastStats = new PlaybackStats(
                session.framesWritten.get(),
                headPos,
                session.audioFocusGranted,
                session.cancelled.get()
            );
            activeSession.compareAndSet(session, null);
            releaseSession(session);
        }
    }

    public void stopPlayback() {
        PlaybackSession prev = activeSession.getAndSet(null);
        if (prev == null) return;
        prev.cancelled.set(true);
        synchronized (prev.stateLock) {
            if (!prev.released.get()) {
                try { prev.track.pause(); } catch (Throwable ignored) {}
                try { prev.track.flush(); } catch (Throwable ignored) {}
                try { prev.track.stop(); } catch (Throwable ignored) {}
            }
        }
    }

    private void releaseSession(PlaybackSession session) {
        synchronized (session.stateLock) {
            if (session.released.compareAndSet(false, true)) {
                try { session.track.stop(); } catch (Throwable ignored) {}
                try { session.track.release(); } catch (Throwable ignored) {}
            }
        }
        if (session.audioManager != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && session.focusRequest instanceof AudioFocusRequest) {
                try { session.audioManager.abandonAudioFocusRequest((AudioFocusRequest) session.focusRequest); } catch (Throwable ignored) {}
            } else if (session.focusListener != null) {
                try { session.audioManager.abandonAudioFocus(session.focusListener); } catch (Throwable ignored) {}
            }
        }
    }
}
