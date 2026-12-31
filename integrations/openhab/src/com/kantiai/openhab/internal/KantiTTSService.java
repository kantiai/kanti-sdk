package com.kantiai.openhab.internal;

import com.kantiai.kanti.Kanti;
import com.kantiai.kanti.KantiException;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import org.openhab.core.audio.AudioFormat;
import org.openhab.core.audio.AudioStream;
import org.openhab.core.audio.ByteArrayAudioStream;
import org.openhab.core.voice.tts.TTSException;
import org.openhab.core.voice.tts.TTSService;
import org.openhab.core.voice.tts.Voice;

/** Lets openHAB speak with the Kanti Tiny voice, inside openHAB itself. */
public final class KantiTTSService implements TTSService {
    static final String ID = "kantitts";

    private static final AudioFormat WAV = format(AudioFormat.CONTAINER_WAVE);
    private static final AudioFormat RAW = format(AudioFormat.CONTAINER_NONE);

    private final Voice voice = new KantiVoice();

    public KantiTTSService() {
        KantiLibrary.load();
    }

    private static AudioFormat format(String container) {
        return new AudioFormat(container, AudioFormat.CODEC_PCM_SIGNED, false, 16, Kanti.SAMPLE_RATE * 16,
                (long) Kanti.SAMPLE_RATE, 1);
    }

    @Override
    public String getId() {
        return ID;
    }

    @Override
    public String getLabel(Locale locale) {
        return "Kanti";
    }

    @Override
    public Set<Voice> getAvailableVoices() {
        return Set.of(voice);
    }

    @Override
    public Set<AudioFormat> getSupportedFormats() {
        return new LinkedHashSet<>(List.of(WAV, RAW));
    }

    @Override
    public AudioStream synthesize(String text, Voice voice, AudioFormat requested) throws TTSException {
        AudioFormat format = requested.isCompatible(WAV) ? WAV : requested.isCompatible(RAW) ? RAW : null;
        if (format == null) {
            throw new TTSException("Kanti speaks 24 kHz, 16-bit, mono WAV or PCM, not " + requested + ".");
        }
        try {
            byte[] wav = Kanti.wav(text);
            return new ByteArrayAudioStream(format == WAV ? wav : Arrays.copyOfRange(wav, 44, wav.length), format);
        } catch (KantiException e) {
            throw new TTSException(e.getMessage(), e);
        }
    }
}
