"""Kanti Tiny text to speech for LiveKit Agents."""

from __future__ import annotations

import kanti_tts
from livekit.agents import (
    DEFAULT_API_CONNECT_OPTIONS,
    APIConnectionError,
    APIConnectOptions,
    tts,
    utils,
)

from .log import logger
from .voice import DEFAULT_SEED, MODEL, SAMPLE_RATE, pcm_blocks


class TTS(tts.TTS):
    def __init__(self, *, seed: int = DEFAULT_SEED) -> None:
        """Speak with Kanti Tiny inside the agent process.

        The voice and its engine are part of the ``kanti-tts`` wheel. Nothing is
        downloaded and no request leaves the machine.

        Args:
            seed: Unsigned 32-bit number. The same text and seed always give the same audio.
        """
        super().__init__(
            capabilities=tts.TTSCapabilities(streaming=False),
            sample_rate=SAMPLE_RATE,
            num_channels=1,
        )
        self._seed = seed

    @property
    def model(self) -> str:
        return MODEL

    @property
    def provider(self) -> str:
        return "Kanti AI"

    def synthesize(
        self, text: str, *, conn_options: APIConnectOptions = DEFAULT_API_CONNECT_OPTIONS
    ) -> ChunkedStream:
        """Speak one piece of text. AgentSession sends the answer sentence by sentence."""
        return ChunkedStream(tts=self, input_text=text, conn_options=conn_options, seed=self._seed)


class ChunkedStream(tts.ChunkedStream):
    def __init__(
        self, *, tts: TTS, input_text: str, conn_options: APIConnectOptions, seed: int
    ) -> None:
        super().__init__(tts=tts, input_text=input_text, conn_options=conn_options)
        self._seed = seed

    async def _run(self, output_emitter: tts.AudioEmitter) -> None:
        output_emitter.initialize(
            request_id=utils.shortuuid(),
            sample_rate=SAMPLE_RATE,
            num_channels=1,
            mime_type="audio/pcm",
        )
        try:
            async for block in pcm_blocks(self._input_text, self._seed):
                output_emitter.push(block)
        except kanti_tts.TextError:
            # LiveKit reports an error for a sentence without audio, so an emoji on its own
            # becomes a tenth of a second of silence.
            logger.warning("nothing to say in %r", self._input_text)
            output_emitter.push(bytes(SAMPLE_RATE // 10 * 2))
        except kanti_tts.KantiError as e:
            raise APIConnectionError(str(e)) from e
        output_emitter.flush()
