#!/usr/bin/env python3
"""Kanti Tiny Voice script for DaVinci Resolve.

Converts timeline markers (whose name or note starts with 'kanti:' or all markers in a chosen color)
or a direct text prompt into offline 24 kHz WAV voiceover clips in the Media Pool and active timeline.
"""
import ctypes
import os
import platform
import tempfile
import threading

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiError(RuntimeError):
    pass


class KantiEmptyTextError(KantiError, ValueError):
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
    tag, lib_name = _platform_tag()
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (
        os.path.join(here, "native", tag, lib_name),
        os.path.join(here, lib_name),
        os.path.join(here, "..", "core", "native", "build", "cross", tag, lib_name),
        os.path.join(here, "..", "core", "native", "build", lib_name),
    ):
        if os.path.isfile(cand):
            return cand
    raise KantiError(f"Could not locate {tag}/{lib_name}")


class KantiResolveEngine:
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
                raise KantiError(f"Synthesis failed ({n})")
            try:
                return [ptr[i] for i in range(n)]
            finally:
                self._lib.kanti_free(ptr)

    def say_wav_file(self, text, out_path, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        with self._lock:
            n = self._lib.kanti_say_wav_file(text.encode("utf-8"), ctypes.c_uint32(seed), out_path.encode("utf-8"))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0:
                raise KantiError(f"Failed writing WAV ({n})")
            return n


def generate_marker_voiceovers(resolve, output_dir=None, marker_color="Blue", seed=DEFAULT_SEED, engine=None):
    """Synthesize DaVinci Resolve timeline markers of marker_color and append them to the Media Pool."""
    eng = engine or KantiResolveEngine()
    pm = resolve.GetProjectManager()
    project = pm.GetCurrentProject()
    timeline = project.GetCurrentTimeline()
    media_pool = project.GetMediaPool()
    markers = timeline.GetMarkers() or {}

    out_dir = output_dir or os.path.join(tempfile.gettempdir(), "kanti_resolve_vo")
    os.makedirs(out_dir, exist_ok=True)
    tl_start = int(timeline.GetStartFrame() or 0) if hasattr(timeline, "GetStartFrame") else 0
    created = []
    for frame_id, info in sorted(markers.items()):
        if marker_color and info.get("color") != marker_color:
            continue
        text = (info.get("note") or info.get("name") or "").strip()
        if not text:
            continue
        wav_path = os.path.join(out_dir, f"kanti_frame_{frame_id}.wav")
        samples = eng.say_wav_file(text, wav_path, seed=seed)
        clips = media_pool.ImportMedia([wav_path])
        if clips:
            media_pool.AppendToTimeline([{"mediaPoolItem": clips[0], "recordFrame": tl_start + int(frame_id), "mediaType": 2}])
        created.append({"frame": int(frame_id), "path": wav_path, "samples": samples})
    return created


if __name__ == "__main__":
    try:
        import DaVinciResolveScript as dvr
        resolve_app = dvr.scriptapp("Resolve")
        if resolve_app:
            items = generate_marker_voiceovers(resolve_app)
            print(f"Kanti Tiny generated {len(items)} voiceover clip(s).")
        else:
            print("DaVinci Resolve is not running.")
    except ImportError:
        print("Run inside DaVinci Resolve (Workspace > Scripts) or import KantiResolveEngine.")
