"""Desktop voice. Futures carry PCM bytes. Only the worker calls the C engine."""
import ctypes as c
import concurrent.futures
import io
import math
import pathlib
import sys
import time
import wave

sample_rate = 24000
SEED = 0x5EED1234
_name = {"darwin": "libkanti.dylib", "win32": "kanti.dll", "linux": "libkanti.so"}[sys.platform]
_dll = c.CDLL(str(pathlib.Path(__file__).resolve().parent / "bin" / _name))
_Sink = c.CFUNCTYPE(None, c.c_void_p, c.c_int, c.c_void_p)
_dll.voice_render.argtypes = (c.c_char_p, c.c_uint32, _Sink, c.c_void_p)
_dll.voice_render.restype = c.c_int
_worker = concurrent.futures.ThreadPoolExecutor(1, thread_name_prefix="kanti")


class TextError(ValueError):
    pass


def _check(text, seed):
    if not isinstance(text, str) or not text.strip() or "\0" in text:
        raise TextError("Enter non-empty English text without NUL.")
    if not isinstance(seed, int) or not 0 <= seed <= 0xffffffff:
        raise ValueError("Seed must be an unsigned 32-bit integer.")


def _run(text, seed, callback=None):
    data = bytearray()
    errors = []
    @_Sink
    def receive(ptr, n, user):
        if errors:
            return
        try:
            block = c.string_at(ptr, 2*n)
            if callback:
                callback(block)
            else:
                data.extend(block)
        except BaseException as exc:
            errors.append(exc)
    result = _dll.voice_render(text.encode(), seed, receive, None)
    if errors:
        raise errors[0]
    if result:
        raise TextError("No speech in this line.")
    return bytes(data)


def say(text, seed=SEED):
    _check(text, seed)
    return _worker.submit(_run, text, seed)


def stream(text, on_samples, seed=SEED):
    _check(text, seed)
    if not callable(on_samples):
        raise TypeError("Provide a callback.")
    return _worker.submit(_run, text, seed, on_samples)


def _clip(text, seed):
    data = _run(text, seed)
    out = io.BytesIO()
    with wave.open(out, "wb") as fp:
        fp.setparams((1, 2, sample_rate, 0, "NONE", ""))
        fp.writeframes(data)
    return out.getvalue(), memoryview(data).cast("h")


class Speaker:
    def __init__(self, play, loudness=lambda v: None):
        self._play, self.loudness = play, loudness
        self.pending = self.audio = None

    def speak(self, text, seed=SEED):
        _check(text, seed)
        if self.pending:
            self.pending.cancel()
        self.pending = _worker.submit(_clip, text, seed)
        return self.pending

    def update(self):
        if self.pending and self.pending.done():
            task, self.pending = self.pending, None
            wav, self.audio = task.result()
            self._play(wav)
            self.start = time.monotonic()
        if self.audio is None:
            return
        i = int((time.monotonic()-self.start)*sample_rate)
        frame = self.audio[i:i+480]
        if not frame:
            self.audio = None
            self.loudness(0.)
        else:
            self.loudness(min(1., math.sqrt(sum(x*x for x in frame)/len(frame))*6/32768))
