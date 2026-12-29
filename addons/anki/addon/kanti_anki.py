"""Kanti Tiny offline card audio generator for Anki."""
import ctypes
import hashlib
import html
import os
import platform
import re
import threading

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiEmptyTextError(ValueError):
    pass


def strip_card_html(raw):
    text = re.sub(r"\[sound:[^\]]+\]", " ", str(raw or ""))
    text = re.sub(r"<[^>]+>", " ", text)
    text = html.unescape(text)
    return re.sub(r"\s+", " ", text).strip()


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
        os.path.join(here, "native", name),
        os.path.join(here, name),
        os.path.join(here, "..", "..", "core", "native", "build", "cross", tag, name),
        os.path.join(here, "..", "..", "core", "native", "build", name),
    ):
        if os.path.isfile(cand):
            return cand
    raise RuntimeError(f"Could not locate {tag}/{name}")


class KantiAnkiEngine:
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

    def generate_card_audio(self, text, media_dir, seed=DEFAULT_SEED):
        clean = strip_card_html(text)
        if not clean:
            raise KantiEmptyTextError("Card field has no readable text.")
        digest = hashlib.sha256(f"{seed}:{clean}".encode("utf-8")).hexdigest()[:16]
        filename = f"kanti_{digest}.wav"
        out_path = os.path.join(media_dir, filename)
        os.makedirs(media_dir, exist_ok=True)
        with self._lock:
            rc = self._lib.kanti_say_wav_file(clean.encode("utf-8"), ctypes.c_uint32(seed), out_path.encode("utf-8"))
        if rc <= 0:
            raise RuntimeError(f"WAV synthesis failed ({rc})")
        return filename, f"[sound:{filename}]", out_path
