#!/usr/bin/env python3
"""Kanti Tiny mod-script-pipe client for Audacity.

Synthesizes English narration offline with Kanti Tiny (24 kHz mono WAV) and imports it
directly into the active Audacity project via Audacity's mod-script-pipe interface.
"""
import argparse
import ctypes
import os
import platform
import tempfile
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


def find_library():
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


class KantiAudacityEngine:
    sample_rate = SAMPLE_RATE
    default_seed = DEFAULT_SEED

    def __init__(self):
        self._lib = ctypes.CDLL(find_library())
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

    def say_wav_file(self, text, path, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        with self._lock:
            n = self._lib.kanti_say_wav_file(text.encode("utf-8"), ctypes.c_uint32(seed), path.encode("utf-8"))
            if n <= 0:
                raise RuntimeError(f"WAV synthesis failed ({n})")
            return n


def format_import_command(wav_path):
    escaped = os.path.abspath(wav_path).replace("\\", "/")
    return f'Import2: Filename="{escaped}"'


def send_audacity_command(command):
    if platform.system() == "Windows":
        to_pipe = r"\\.\pipe\ToSrvPipe"
        from_pipe = r"\\.\pipe\FromSrvPipe"
        eol = "\r\n\0"
    else:
        uid = os.getuid()
        to_pipe = f"/tmp/audacity_script_pipe.to.{uid}"
        from_pipe = f"/tmp/audacity_script_pipe.from.{uid}"
        eol = "\n"

    with open(to_pipe, "w", encoding="utf-8") as w, open(from_pipe, "r", encoding="utf-8") as r:
        w.write(command + eol)
        w.flush()
        response = []
        while True:
            line = r.readline()
            if not line or line.strip() == "" and response:
                break
            response.append(line)
            if "BatchCommand finished:" in line:
                break
        return "".join(response)


def main():
    parser = argparse.ArgumentParser(description="Generate Kanti Tiny speech and import into Audacity via mod-script-pipe.")
    parser.add_argument("text", help="English text to synthesize")
    parser.add_argument("-o", "--out", help="Output WAV path (defaults to temp file)")
    parser.add_argument("--seed", default=hex(DEFAULT_SEED), help="Synthesis seed")
    parser.add_argument("--no-pipe", action="store_true", help="Write WAV only without sending to Audacity pipe")
    args = parser.parse_args()

    engine = KantiAudacityEngine()
    wav_path = args.out or os.path.join(tempfile.gettempdir(), "kanti_audacity.wav")
    samples = engine.say_wav_file(args.text, wav_path, seed=int(args.seed, 0))
    cmd = format_import_command(wav_path)
    if args.no_pipe:
        print(f"Wrote {wav_path} ({samples} samples). Pipe command: {cmd}")
    else:
        resp = send_audacity_command(cmd)
        print(resp.strip())


if __name__ == "__main__":
    main()
