"""Kanti Tiny for OpenVoiceOS and Neon: English speech made on the device."""

import kanti_tts
from ovos_plugin_manager.templates.tts import TTS
from ovos_utils import classproperty

VOICE = "kanti-tiny"

KantiTTSPluginConfig = {
    "en-US": [
        {
            "lang": "en-US",
            "voice": VOICE,
            "meta": {
                "display_name": "Kanti Tiny",
                "offline": True,
                "gender": "",
                "priority": 40,
            },
        }
    ]
}


class KantiTTSPlugin(TTS):
    """Speaks with Kanti Tiny. The voice and its engine are part of the kanti-tts wheel."""

    def __init__(self, config=None):
        super().__init__(config=config, audio_ext="wav")
        self.seed = int(self.config.get("seed", kanti_tts.DEFAULT_SEED))

    @classproperty
    def available_languages(cls) -> set:
        return {"en-US"}

    def get_tts(self, sentence, wav_file, lang=None, voice=None):
        """Write the speech to wav_file."""
        kanti_tts.write_wav(wav_file, sentence, self.seed)
        return wav_file, None
