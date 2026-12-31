"""Loads the plugin through OpenVoiceOS's own plugin manager. No key and no network."""

import tempfile
import unittest
import wave
from pathlib import Path

from ovos_plugin_manager.tts import OVOSTTSFactory, find_tts_plugins, get_tts_supported_langs
from reference import EXPECTED, SENTENCES, line


class KantiInOVOS(unittest.TestCase):
    def test_reference_sentences(self):
        self.assertIn("ovos-tts-plugin-kanti", find_tts_plugins())
        voice = OVOSTTSFactory.create({"module": "ovos-tts-plugin-kanti", "lang": "en-US"})
        with tempfile.TemporaryDirectory() as folder:
            for i, sentence in enumerate(SENTENCES, 1):
                path, _ = voice.get_tts(sentence, str(Path(folder, f"{i}.wav")))
                with wave.open(path) as f:
                    self.assertEqual((f.getframerate(), f.getnchannels()), (24000, 1))
                    self.assertEqual(line(i, f.readframes(f.getnframes())), EXPECTED[i - 1])

    def test_offered_for_english(self):
        self.assertIn("ovos-tts-plugin-kanti", get_tts_supported_langs()["en-US"])


if __name__ == "__main__":
    unittest.main()
