"""A tool that turns text into a WAV file and can play it."""

import uuid
from pathlib import Path

import kanti_tts
from llama_index.core.tools.tool_spec.base import BaseToolSpec


class KantiToolSpec(BaseToolSpec):
    """
    Say text with Kanti Tiny. The speech is made on this computer.

    Args:
        folder: Where the WAV files go. The model cannot choose another place.
        play: Also play the speech through the speakers of this computer.
        seed: The same text and seed always give the same audio.

    """

    spec_functions = ["speak"]

    def __init__(
        self,
        folder: str | Path = ".",
        play: bool = False,
        seed: int = kanti_tts.DEFAULT_SEED,
    ) -> None:
        self.folder = Path(folder)
        self.play = play
        self.seed = seed

    def speak(self, text: str) -> str:
        """
        Say English text out loud.

        Returns the length of the speech and the path of the WAV file.

        Args:
            text (str): The English text to say.

        """
        self.folder.mkdir(parents=True, exist_ok=True)
        path = (self.folder / f"kanti-{uuid.uuid4().hex[:12]}.wav").resolve()
        kanti_tts.write_wav(path, text, self.seed)
        if self.play:
            kanti_tts.speak(text, self.seed)
        seconds = round((path.stat().st_size - 44) / 2 / kanti_tts.sample_rate, 2)
        return f"Said {seconds} seconds of speech. WAV file: {path}"
