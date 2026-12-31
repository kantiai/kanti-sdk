"""Kanti Tiny for LangChain: let an agent speak English, with no API key."""

from .speech import speech_stream
from .tool import KantiSpeechTool

__version__ = "1.0.0"
__all__ = ["KantiSpeechTool", "speech_stream"]
