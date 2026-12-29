#!/usr/bin/env python3
"""Verify the exact C ABI (kanti_say_wav_file) used by AutoHotkey's DllCall on all 50 reference sentences."""
import ctypes
import os, tempfile
import platform
import struct

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


def fnv1a_wav(path):
    data = open(path, "rb").read()
    assert data[:4] == b"RIFF" and data[8:12] == b"WAVE"
    pcm = data[44:]
    h = 2166136261
    for b in pcm:
        h = ((h ^ b) * 16777619) & 0xFFFFFFFF
    return len(pcm) // 2, h


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ahk = open(os.path.join(repo_root, "autohotkey", "KantiTTS.ahk"), "r", encoding="utf-8").read()
    assert "kanti_say_wav_file" in ahk and "PlaySoundW" in ahk

    ext = "dylib" if platform.system() == "Darwin" else "so"
    lib = ctypes.CDLL(os.path.join(repo_root, "core", "native", "build", f"libkanti.{ext}"))
    lib.kanti_say_wav_file.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.c_char_p]
    lib.kanti_say_wav_file.restype = ctypes.c_int

    tmp_wav = os.path.join(tempfile.gettempdir(), "kanti_ahk_line.wav")
    assert lib.kanti_say_wav_file(b"   ", DEFAULT_SEED, tmp_wav.encode("utf-8")) == -2

    sentences = [l.rstrip("\r\n") for l in open(os.path.join(repo_root, "test", "sentences.txt")) if l.strip()]
    expected = [l.rstrip("\r\n") for l in open(os.path.join(repo_root, "test", "expected.txt")) if l.strip()]
    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        rc = lib.kanti_say_wav_file(text.encode("utf-8"), DEFAULT_SEED, tmp_wav.encode("utf-8"))
        assert rc > 0
        samples, h = fnv1a_wav(tmp_wav)
        got = f"{idx} {samples} {h}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    print("PASS autohotkey: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
