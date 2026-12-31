package com.kantiai.openhab.internal;

import java.util.Locale;
import org.openhab.core.voice.tts.Voice;

/** The one voice of this add-on. */
final class KantiVoice implements Voice {
    @Override
    public String getUID() {
        return KantiTTSService.ID + ":tiny";
    }

    @Override
    public String getLabel() {
        return "Kanti Tiny";
    }

    @Override
    public Locale getLocale() {
        return Locale.US;
    }
}
