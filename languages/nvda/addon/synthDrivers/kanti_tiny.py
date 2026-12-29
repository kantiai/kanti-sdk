"""NVDA speech synthesizer driver for Kanti Tiny (24 kHz mono English TTS)."""
from __future__ import annotations

import ctypes
import os
import queue
import sys
import threading
from pathlib import Path

import nvwave
from speech.commands import BreakCommand, CharacterModeCommand, IndexCommand
from synthDriverHandler import (
    SynthDriver as BaseSynthDriver,
    synthDoneSpeaking,
    synthIndexReached,
)

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234

_STREAM_CB = ctypes.CFUNCTYPE(
    ctypes.c_int,
    ctypes.POINTER(ctypes.c_int16),
    ctypes.c_size_t,
    ctypes.c_void_p,
)


def _find_library() -> str:
    env_lib = os.environ.get("KANTI_LIB")
    if env_lib and os.path.exists(env_lib):
        return env_lib
    here = Path(__file__).resolve().parent
    arch = "x64" if sys.maxsize > 2**32 else "x86"
    candidates = [
        here / "lib" / arch / "kanti.dll",
        here / "lib" / "kanti.dll",
        here / "kanti.dll",
    ]
    for p in candidates:
        if p.exists():
            return str(p)
    return "kanti.dll"


class SynthDriver(BaseSynthDriver):
    name = "kanti_tiny"
    description = "Kanti Tiny (24 kHz English)"

    supportedSettings = ()
    supportedCommands = {
        IndexCommand,
        CharacterModeCommand,
        BreakCommand,
    }
    supportedNotifications = {
        synthIndexReached,
        synthDoneSpeaking,
    }

    @classmethod
    def check(cls) -> bool:
        try:
            path = _find_library()
            ctypes.CDLL(path)
            return True
        except OSError:
            return False

    def __init__(self):
        super().__init__()
        self._lib = ctypes.CDLL(_find_library())
        self._lib.kanti_init.restype = ctypes.c_int
        self._lib.kanti_stream.argtypes = [
            ctypes.c_char_p,
            ctypes.c_uint32,
            _STREAM_CB,
            ctypes.c_void_p,
        ]
        self._lib.kanti_stream.restype = ctypes.c_int
        self._lib.kanti_init()

        self._player = nvwave.WavePlayer(
            channels=1,
            samplesPerSec=SAMPLE_RATE,
            bitsPerSample=16,
            outputDevice=None,
        )
        self._queue: queue.Queue = queue.Queue()
        self._cancel_event = threading.Event()
        self._shutdown = threading.Event()
        self._worker = threading.Thread(target=self._worker_loop, name="kanti-nvda-worker", daemon=True)
        self._worker.start()

    def speak(self, speechSequence):
        self._queue.put(list(speechSequence))

    def cancel(self):
        self._cancel_event.set()
        while True:
            try:
                self._queue.get_nowait()
                self._queue.task_done()
            except queue.Empty:
                break
        self._player.stop()

    def pause(self, switch: bool):
        self._player.pause(switch)

    def terminate(self):
        self._shutdown.set()
        self.cancel()
        self._queue.put(None)
        self._worker.join(timeout=2.0)
        self._player.close()

    def _worker_loop(self):
        while not self._shutdown.is_set():
            item = self._queue.get()
            if item is None:
                self._queue.task_done()
                break
            try:
                self._cancel_event.clear()
                self._process_sequence(item)
            finally:
                self._queue.task_done()

    def _process_sequence(self, seq):
        text_parts: list[str] = []
        char_mode = False

        def flush_text():
            if not text_parts:
                return
            joined = " ".join(text_parts).strip()
            text_parts.clear()
            if not joined or self._cancel_event.is_set():
                return
            self._speak_text(joined)

        for item in seq:
            if self._cancel_event.is_set():
                break
            if isinstance(item, str):
                s = " ".join(item) if char_mode else item
                if s.strip():
                    text_parts.append(s)
            elif isinstance(item, IndexCommand):
                flush_text()
                if not self._cancel_event.is_set():
                    synthIndexReached.notify(synth=self, index=item.index)
            elif isinstance(item, CharacterModeCommand):
                flush_text()
                char_mode = bool(item.state)
            elif isinstance(item, BreakCommand):
                flush_text()
                if not self._cancel_event.is_set() and getattr(item, "time", 0) > 0:
                    silence_samples = int(SAMPLE_RATE * (item.time / 1000.0))
                    if silence_samples > 0:
                        self._player.feed(b"\x00\x00" * silence_samples)

        flush_text()
        if not self._cancel_event.is_set():
            self._player.idle()
            synthDoneSpeaking.notify(synth=self)

    def _speak_text(self, text: str):
        def _cb(pcm_ptr, count, _user):
            if self._cancel_event.is_set() or self._shutdown.is_set():
                return 1
            raw = ctypes.string_at(pcm_ptr, count * 2)
            self._player.feed(raw)
            return 0

        cb = _STREAM_CB(_cb)
        self._lib.kanti_stream(text.encode("utf-8"), ctypes.c_uint32(DEFAULT_SEED), cb, None)
