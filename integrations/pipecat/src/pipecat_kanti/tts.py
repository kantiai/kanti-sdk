"""Kanti Tiny text to speech service for Pipecat."""

from collections.abc import AsyncGenerator
from dataclasses import dataclass, field
from typing import Any

import kanti_tts
from loguru import logger
from pipecat.frames.frames import ErrorFrame, Frame, TTSAudioRawFrame
from pipecat.services.settings import TTSSettings
from pipecat.services.tts_service import TTSService
from pipecat.transcriptions.language import Language
from pipecat.utils.tracing.service_decorators import traced_tts
from pipecat.utils.types import NOT_GIVEN, NotGiven, assert_given

from .voice import DEFAULT_SEED, MODEL, SAMPLE_RATE, pcm_blocks


@dataclass
class KantiTTSSettings(TTSSettings):
    """Settings for KantiTTSService.

    Parameters:
        seed: Unsigned 32-bit number. The same text and seed always give the same audio.
    """

    seed: int | NotGiven = field(default_factory=lambda: NOT_GIVEN)


class KantiTTSService(TTSService):
    """Speak with Kanti Tiny inside the bot process.

    The voice and its engine are part of the ``kanti-tts`` wheel. Nothing is
    downloaded and no request leaves the machine.

    Example::

        tts = KantiTTSService()
    """

    Settings = KantiTTSSettings
    _settings: Settings

    def __init__(self, *, settings: Settings | None = None, **kwargs):
        """Initialize the service.

        Args:
            settings: Runtime-updatable settings.
            **kwargs: Additional arguments passed to the parent ``TTSService``.
        """
        default_settings = self.Settings(
            model=MODEL, voice=MODEL, language=Language.EN, seed=DEFAULT_SEED
        )
        if settings is not None:
            default_settings.apply_update(settings)
        super().__init__(
            push_start_frame=True, push_stop_frames=True, settings=default_settings, **kwargs
        )

    def can_generate_metrics(self) -> bool:
        """Check if this service can generate processing metrics.

        Returns:
            True, as this service supports metrics.
        """
        return True

    async def _update_settings(self, delta: Settings) -> dict[str, Any]:
        """Apply a settings delta. The seed counts from the next sentence on."""
        changed = await super()._update_settings(delta)
        if changed:
            self._warn_unhandled_updated_settings(changed.keys() - {"seed"})
        return changed

    @traced_tts
    async def run_tts(self, text: str, context_id: str) -> AsyncGenerator[Frame, None]:
        """Generate speech from text.

        Args:
            text: The text to speak.
            context_id: Unique identifier for this TTS context.

        Yields:
            Frame: Audio frames with the speech, or an error frame.
        """
        try:
            await self.start_tts_usage_metrics(text)
            async for frame in self._stream_audio_frames_from_iterator(
                pcm_blocks(text, assert_given(self._settings.seed)),
                in_sample_rate=SAMPLE_RATE,
                context_id=context_id,
            ):
                await self.stop_ttfb_metrics()
                yield frame
        except kanti_tts.TextError:
            # Pipecat waits three seconds and reports an error for a sentence without audio,
            # so an emoji on its own becomes a tenth of a second of silence.
            logger.warning(f"{self}: nothing to say in [{text}]")
            yield TTSAudioRawFrame(
                bytes(SAMPLE_RATE // 10 * 2), SAMPLE_RATE, 1, context_id=context_id
            )
        except Exception as e:
            yield ErrorFrame(error=f"Kanti could not speak: {e}")
        finally:
            await self.stop_ttfb_metrics()
