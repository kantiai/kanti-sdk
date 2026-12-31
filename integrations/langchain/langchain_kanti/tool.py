"""A tool that turns text into a WAV file and can play it."""

import uuid
from pathlib import Path
from typing import Any, Literal

import kanti_tts
from langchain_core.tools import BaseTool, ToolException
from pydantic import BaseModel, Field

from .voice import DEFAULT_SEED, SAMPLE_RATE


class KantiSpeechInput(BaseModel):
    """What the model fills in."""

    text: str = Field(description="The English text to say.")


class KantiSpeechTool(BaseTool):
    """Say text with Kanti Tiny. The speech is made on this computer.

    Example:
        ```python
        from langchain_kanti import KantiSpeechTool

        print(KantiSpeechTool().invoke({"text": "Your report is ready."}))
        ```
    """

    name: str = "speak"
    description: str = (
        "Say English text out loud. Input is the text. "
        "Returns the length of the speech and the path of the WAV file."
    )
    args_schema: type[BaseModel] = KantiSpeechInput
    response_format: Literal["content", "content_and_artifact"] = "content_and_artifact"
    handle_tool_error: bool = True

    folder: Path = Path(".")
    """Where the WAV files go. The model cannot choose another place."""
    play: bool = False
    """Also play the speech through the speakers of this computer."""
    seed: int = DEFAULT_SEED
    """The same text and seed always give the same audio."""

    def _run(self, text: str, **_: Any) -> tuple[str, dict[str, Any]]:
        self.folder.mkdir(parents=True, exist_ok=True)
        path = (self.folder / f"kanti-{uuid.uuid4().hex[:12]}.wav").resolve()
        try:
            kanti_tts.write_wav(path, text, self.seed)
            if self.play:
                kanti_tts.speak(text, self.seed)
        except kanti_tts.KantiError as e:
            raise ToolException(str(e)) from e
        seconds = round((path.stat().st_size - 44) / 2 / SAMPLE_RATE, 2)
        return (
            f"Said {seconds} seconds of speech. WAV file: {path}",
            {"path": str(path), "seconds": seconds, "sample_rate": SAMPLE_RATE},
        )
