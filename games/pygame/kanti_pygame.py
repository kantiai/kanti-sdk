"""Your pygame characters talk. The voice is made on the player's computer, offline."""
import array
import concurrent.futures
import io
import math
import time
import wave

import kanti_tts
from kanti_tts import TextError, sample_rate, DEFAULT_SEED as SEED

__version__ = "1.0.1"
__all__ = ["KantiSay", "say", "stream", "TextError", "sample_rate", "SEED"]
_worker = concurrent.futures.ThreadPoolExecutor(1, thread_name_prefix="kanti")
_WINDOW = sample_rate // 50


def _check(text):
    if not isinstance(text, str) or not text.strip() or "\0" in text:
        raise TextError("Enter non-empty English text without NUL characters.")


def say(text, seed=SEED):
    """Return a Future of signed 16-bit mono bytes at 24000 Hz."""
    _check(text)
    return _worker.submit(lambda: kanti_tts.say(text, seed).tobytes())


def stream(text, on_samples, seed=SEED):
    """Call on_samples with blocks of bytes on the worker thread while the voice is made."""
    _check(text)
    return _worker.submit(kanti_tts.stream, text, lambda block: on_samples(block.tobytes()), seed)


def _clip(text, seed):
    samples = kanti_tts.say(text, seed)
    out = io.BytesIO()
    with wave.open(out, "wb") as f:
        f.setparams((1, 2, sample_rate, 0, "NONE", ""))
        f.writeframes(samples.tobytes())
    levels = array.array("f")
    for i in range(0, len(samples), _WINDOW):
        part = samples[i:i + _WINDOW]
        levels.append(min(1., 6 * math.sqrt(sum(x * x for x in part) / len(part)) / 32768))
    return out.getvalue(), levels


class KantiSay:
    """One talking character. Call update() once per frame."""

    def __init__(self, loudness=None):
        self.on_loudness = loudness
        self.loudness = 0.
        self.channel = None
        self._pending = self._levels = None

    @property
    def speaking(self):
        """True from speak() until the line has ended."""
        return self._pending is not None or self._levels is not None

    def speak(self, text, seed=SEED):
        """Say a line. It replaces the line that is playing."""
        _check(text)
        self.stop()
        self._pending = _worker.submit(_clip, text, seed)
        return self._pending

    def stop(self):
        if self._pending:
            self._pending.cancel()
        if self._levels is not None and self._busy():
            self.channel.stop()
        self._pending = self._levels = None
        self._meter(0.)

    def update(self):
        if self._pending and self._pending.done():
            task, self._pending = self._pending, None
            wav, levels = task.result()
            self._play(wav)
            self._levels, self._start = levels, time.monotonic()
        if self._levels is not None:
            i = int((time.monotonic() - self._start) * 50)
            self._meter(self._levels[i] if i < len(self._levels) else 0.)
            if i >= len(self._levels) and not self._busy():
                self._levels = None

    def _play(self, wav):
        import pygame
        self._sound = pygame.mixer.Sound(file=io.BytesIO(wav))
        self.channel = self._sound.play()
        if self.channel is None:
            raise RuntimeError("All pygame mixer channels are busy. Raise pygame.mixer.set_num_channels().")

    def _busy(self):
        # Another sound may have taken the channel after our line ended.
        return self.channel is not None and self.channel.get_sound() is self._sound

    def _meter(self, value):
        if value != self.loudness:
            self.loudness = value
            if self.on_loudness:
                self.on_loudness(value)
