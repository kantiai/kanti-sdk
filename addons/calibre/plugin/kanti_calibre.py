"""Kanti Tiny offline audiobook/excerpt WAV generator for Calibre."""
import ctypes
import hashlib
import html
import os
import pkgutil
import platform
import re
import tempfile
import threading
import zipfile

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiEmptyTextError(ValueError):
    pass


def html_to_plain_text(markup):
    text = re.sub(r"<(script|style)[^>]*>[\s\S]*?</\1>", " ", str(markup or ""), flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    return re.sub(r"\s+", " ", html.unescape(text)).strip()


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


def _extract_bundled_library(tag, name):
    rel_path = f"native/{tag}/{name}"
    data = None
    if __package__:
        try:
            data = pkgutil.get_data(__package__, rel_path)
        except Exception:
            data = None
    if data is None:
        here = os.path.abspath(__file__)
        if ".zip" in here:
            zip_path = here.split(".zip", 1)[0] + ".zip"
            if os.path.isfile(zip_path):
                with zipfile.ZipFile(zip_path, "r") as zf:
                    if rel_path in zf.namelist():
                        data = zf.read(rel_path)
    if not data:
        return None
    digest = hashlib.sha256(data).hexdigest()[:12]
    try:
        from calibre.constants import cache_dir
        base_dir = os.path.join(cache_dir(), "kanti_tts_native", tag)
    except Exception:
        base_dir = os.path.join(tempfile.gettempdir(), "kanti_calibre_native", tag)
    os.makedirs(base_dir, exist_ok=True)
    dst = os.path.join(base_dir, f"{digest}_{name}")
    if not os.path.isfile(dst):
        tmp = f"{dst}.part.{os.getpid()}"
        with open(tmp, "wb") as f:
            f.write(data)
        os.replace(tmp, dst)
    return dst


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
    extracted = _extract_bundled_library(tag, name)
    if extracted and os.path.isfile(extracted):
        return extracted
    raise RuntimeError(f"Could not locate {tag}/{name}")


class KantiCalibreEngine:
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

    def render_chapters_to_wav(self, chapters, out_dir, seed=DEFAULT_SEED):
        """Render an iterable of (title, text_or_html) chapters to numbered 24 kHz WAV files."""
        os.makedirs(out_dir, exist_ok=True)
        written = []
        for idx, (title, body) in enumerate(chapters, 1):
            clean = html_to_plain_text(body)
            if not clean:
                continue
            safe = re.sub(r"[^A-Za-z0-9_-]+", "_", title).strip("_")[:40] or f"chapter_{idx:02d}"
            out_path = os.path.join(out_dir, f"{idx:02d}_{safe}.wav")
            with self._lock:
                rc = self._lib.kanti_say_wav_file(clean.encode("utf-8"), ctypes.c_uint32(seed), out_path.encode("utf-8"))
            if rc <= 0:
                raise RuntimeError(f"Failed rendering chapter {idx} ({rc})")
            written.append(out_path)
        return written
