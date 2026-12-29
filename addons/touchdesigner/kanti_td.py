"""Kanti Tiny Script CHOP and WAV generator for TouchDesigner.

Synthesizes English speech offline on a background thread so TouchDesigner's 60 fps cook never drops frames.
Use in a Script CHOP (`onCook`) or call `speak_to_chop` / `say_wav_file` from a Text DAT.
"""
import ctypes
import os
import platform
import threading

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiEmptyTextError(ValueError):
    pass


def _platform_tag():
    sys_name = platform.system()
    mach = platform.machine().lower()
    if sys_name == "Darwin":
        arch = "arm64" if mach in ("arm64", "aarch64") else "x86_64"
        return f"darwin-{arch}", "libkanti.dylib"
    if sys_name == "Windows":
        return "windows-x86_64", "kanti.dll"
    arch = "aarch64" if mach in ("arm64", "aarch64") else "x86_64"
    return f"linux-{arch}", "libkanti.so"


def find_library(explicit_path=None):
    if explicit_path and os.path.isfile(explicit_path):
        return explicit_path
    env_path = os.environ.get("KANTI_LIB_PATH")
    if env_path and os.path.isfile(env_path):
        return env_path
    tag, name = _platform_tag()
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (
        os.path.join(here, "native", tag, name),
        os.path.join(here, name),
        os.path.join(here, "..", "core", "native", "build", "cross", tag, name),
        os.path.join(here, "..", "core", "native", "build", name),
    ):
        if os.path.isfile(cand):
            return cand
    raise RuntimeError(f"Could not locate {tag}/{name}")


class KantiTouchDesigner:
    sample_rate = SAMPLE_RATE
    default_seed = DEFAULT_SEED

    def __init__(self, lib_path=None):
        self._lib = ctypes.CDLL(find_library(lib_path))
        self._lib.kanti_init.argtypes = []
        self._lib.kanti_say_pcm.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_int16))]
        self._lib.kanti_say_pcm.restype = ctypes.c_int
        self._lib.kanti_say_wav_file.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.c_char_p]
        self._lib.kanti_say_wav_file.restype = ctypes.c_int
        self._lib.kanti_free.argtypes = [ctypes.c_void_p]
        self._lock = threading.Lock()
        self._latest_floats = []
        self._lib.kanti_init()

    def say(self, text, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        ptr = ctypes.POINTER(ctypes.c_int16)()
        with self._lock:
            n = self._lib.kanti_say_pcm(text.encode("utf-8"), ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise RuntimeError(f"Synthesis failed ({n})")
            try:
                return [ptr[i] for i in range(n)]
            finally:
                self._lib.kanti_free(ptr)

    def say_floats(self, text, seed=DEFAULT_SEED):
        return [s / 32768.0 for s in self.say(text, seed=seed)]

    def speak_async(self, text, on_ready=None, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        def _job():
            floats = self.say_floats(text, seed=seed)
            self._latest_floats = floats
            if on_ready:
                on_ready(floats)
        t = threading.Thread(target=_job, daemon=True)
        t.start()
        return t

    def fill_script_chop(self, script_op, samples=None):
        """Populate a TouchDesigner Script CHOP with a 24 kHz mono 'kanti' audio channel."""
        vals = samples if samples is not None else self._latest_floats
        script_op.clear()
        script_op.rate = SAMPLE_RATE
        script_op.numSamples = len(vals)
        ch = script_op.appendChan("kanti")
        ch.vals = vals
        return ch
