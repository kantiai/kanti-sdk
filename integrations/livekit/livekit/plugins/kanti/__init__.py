"""Kanti Tiny plugin for LiveKit Agents: English speech made inside your agent, with no API key."""

from livekit.agents import Plugin

from .log import logger
from .tts import TTS, ChunkedStream
from .version import __version__

__all__ = ["TTS", "ChunkedStream", "__version__"]


class KantiPlugin(Plugin):
    def __init__(self) -> None:
        super().__init__(__name__, __version__, __package__, logger)


Plugin.register_plugin(KantiPlugin())
