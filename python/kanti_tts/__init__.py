"""Kanti Tiny, offline English speech at 24 kHz."""
import asyncio
import ctypes as C
from array import array
from io import BytesIO
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import uuid
import wave

sample_rate = 24000
DEFAULT_SEED = 0x5EED1234
_lock = threading.Lock()
_local = threading.local()
_library = None
_sink = C.CFUNCTYPE(None, C.POINTER(C.c_int16), C.c_int, C.c_void_p)


class KantiError(Exception):
    """The voice could not render or play audio."""


class TextError(KantiError, ValueError):
    """The input does not contain speakable text."""


def _load():
    global _library
    if _library is None:
        suffix = {"win32": ".dll", "darwin": ".dylib"}.get(sys.platform, ".so")
        lib = C.CDLL(str(Path(__file__).with_name("voice" + suffix)))
        lib.voice_init.argtypes = []
        lib.voice_init.restype = None
        lib.voice_render.argtypes = [C.c_char_p, C.c_uint32, _sink, C.c_void_p]
        lib.voice_render.restype = C.c_int
        lib.voice_init()
        _library = lib
    return _library


def stream(text, on_samples, seed=DEFAULT_SEED):
    """Call on_samples with owned arrays of signed shorts on the calling thread."""
    if not isinstance(text, str) or not text.strip() or "\0" in text:
        raise TextError("Enter non-empty English text without NUL characters.")
    if not isinstance(seed, int) or isinstance(seed, bool) or not 0 <= seed <= 0xFFFFFFFF:
        raise ValueError("Seed must be an unsigned 32-bit integer.")
    if not callable(on_samples):
        raise TypeError("Pass a callable for on_samples.")
    if getattr(_local, "active", False):
        raise KantiError("Do not start speech inside an audio callback.")
    failure = None

    @_sink
    def receive(data, count, user):
        nonlocal failure
        if failure is not None:
            return
        # ctypes otherwise prints callback exceptions and drops them.
        try:
            chunk = array("h")
            chunk.frombytes(C.string_at(data, count * 2))
            on_samples(chunk)
        except BaseException as exc:
            failure = exc

    with _lock:
        _local.active = True
        try:
            status = _load().voice_render(text.encode("utf-8"), seed, receive, None)
        finally:
            _local.active = False
    if failure is not None:
        raise failure
    if status:
        raise TextError("No speech. Enter English text.")


def say(text, seed=DEFAULT_SEED, *, numpy=False):
    """Return mono PCM as array('h'), or as a NumPy int16 array."""
    if numpy:
        import numpy as np
    samples = array("h")
    stream(text, samples.extend, seed)
    return np.frombuffer(samples, dtype=np.int16) if numpy else samples


def write_wav(file, text, seed=DEFAULT_SEED):
    """Write a WAV to a path or a seekable binary file. After a failed save the old file is still there."""
    target = os.path.realpath(file) if isinstance(file, (str, os.PathLike)) else None
    if target is None or os.path.exists(target) and not os.path.isfile(target):
        return _write(file if target is None else target, text, seed)
    # Write beside the target and swap it in when it is complete.
    part = f"{target}.{uuid.uuid4().hex}.part"
    try:
        with open(part, "xb") as out:
            _write(out, text, seed)
        if os.path.exists(target):
            shutil.copymode(target, part)
        os.replace(part, target)
    except BaseException:
        if os.path.exists(part):
            os.unlink(part)
        raise


def _write(file, text, seed):
    with wave.open(file, "wb") as out:
        out.setparams((1, 2, sample_rate, 0, "NONE", ""))
        def write(chunk):
            if sys.byteorder != "little":
                chunk.byteswap()
            out.writeframesraw(chunk.tobytes())
        stream(text, write, seed)


def speak(text, seed=DEFAULT_SEED):
    """Play through the local system player and wait for it to finish."""
    try:
        if sys.platform == "win32":
            import winsound
            buf = BytesIO()
            write_wav(buf, text, seed)
            winsound.PlaySound(buf.getvalue(), winsound.SND_MEMORY)
            return
        player = "afplay" if sys.platform == "darwin" else "aplay"
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder, "speech.wav")
            write_wav(path, text, seed)
            subprocess.run([player, str(path)], check=True)
    except (OSError, subprocess.CalledProcessError, RuntimeError) as exc:
        raise KantiError(f"Could not play speech: {exc}") from exc


async def say_async(text, seed=DEFAULT_SEED, *, numpy=False):
    """Render on an executor thread."""
    return await asyncio.to_thread(say, text, seed, numpy=numpy)


async def speak_async(text, seed=DEFAULT_SEED):
    """Render and play on an executor thread."""
    await asyncio.to_thread(speak, text, seed)


async def stream_async(text, on_samples, seed=DEFAULT_SEED):
    """Render on a worker thread. The callback runs there too."""
    await asyncio.to_thread(stream, text, on_samples, seed)
