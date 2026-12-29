"""Kanti Tiny native ctypes wrapper for Blender."""
import ctypes
import os
import platform
import threading

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiError(RuntimeError):
    pass


class KantiEmptyTextError(KantiError, ValueError):
    pass


class KantiSynthesisError(KantiError):
    pass


_PCM_CB = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.POINTER(ctypes.c_int16), ctypes.c_int, ctypes.c_void_p)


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
    tag, lib_name = _platform_tag()
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (
        os.path.join(here, "native", tag, lib_name),
        os.path.join(here, "native", lib_name),
        os.path.join(here, lib_name),
        os.path.join(here, "..", "..", "core", "native", "build", "cross", tag, lib_name),
        os.path.join(here, "..", "..", "core", "native", "build", lib_name),
    ):
        if os.path.isfile(cand):
            return cand
    raise KantiError(f"Could not locate {tag}/{lib_name}; build core/native or set KANTI_LIB_PATH.")


class KantiEngine:
    sample_rate = SAMPLE_RATE
    default_seed = DEFAULT_SEED

    def __init__(self, lib_path=None):
        self._lib = ctypes.CDLL(find_library(lib_path))
        self._lib.kanti_init.argtypes = []
        self._lib.kanti_init.restype = None
        self._lib.kanti_say_pcm.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_int16))]
        self._lib.kanti_say_pcm.restype = ctypes.c_int
        self._lib.kanti_say_wav.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_uint8))]
        self._lib.kanti_say_wav.restype = ctypes.c_int
        self._lib.kanti_stream.argtypes = [ctypes.c_char_p, ctypes.c_uint32, _PCM_CB, ctypes.c_void_p]
        self._lib.kanti_stream.restype = ctypes.c_int
        self._lib.kanti_free.argtypes = [ctypes.c_void_p]
        self._lib.kanti_free.restype = None
        self._lock = threading.Lock()
        self._lib.kanti_init()

    def _validate(self, text):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        return text.encode("utf-8")

    def say(self, text, seed=DEFAULT_SEED):
        raw = self._validate(text)
        ptr = ctypes.POINTER(ctypes.c_int16)()
        with self._lock:
            n = self._lib.kanti_say_pcm(raw, ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise KantiSynthesisError(f"Synthesis failed ({n})")
            try:
                return [ptr[i] for i in range(n)]
            finally:
                self._lib.kanti_free(ptr)

    def say_wav(self, text, seed=DEFAULT_SEED):
        raw = self._validate(text)
        ptr = ctypes.POINTER(ctypes.c_uint8)()
        with self._lock:
            n = self._lib.kanti_say_wav(raw, ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise KantiSynthesisError(f"WAV synthesis failed ({n})")
            try:
                return ctypes.string_at(ptr, n)
            finally:
                self._lib.kanti_free(ptr)

    def stream(self, text, on_samples, seed=DEFAULT_SEED):
        raw = self._validate(text)
        @_PCM_CB
        def _cb(pcm_ptr, count, _u):
            res = on_samples([pcm_ptr[i] for i in range(count)])
            return 1 if res is False else 0
        with self._lock:
            rc = self._lib.kanti_stream(raw, ctypes.c_uint32(seed), _cb, None)
            if rc == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if rc < 0:
                raise KantiSynthesisError(f"Stream failed ({rc})")
            return rc
