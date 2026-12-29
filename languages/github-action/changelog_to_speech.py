#!/usr/bin/env python3
"""Turn a CHANGELOG.md section (or plain text) into a 24 kHz mono WAV using libkanti."""
import argparse
import ctypes
import os
import re
import sys
from pathlib import Path

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


def extract_latest_changelog(markdown: str) -> str:
    """Extract the first release section (## heading) and clean markdown into spoken English."""
    lines = markdown.splitlines()
    section: list[str] = []
    started = False
    for line in lines:
        if re.match(r"^##\s+", line):
            if started:
                break
            started = True
            heading = re.sub(r"^##\s+", "", line).strip()
            heading = re.sub(r"[\[\]]", "", heading)
            section.append(f"Release {heading}.")
            continue
        if started:
            section.append(line)
    if not section:
        section = lines

    cleaned: list[str] = []
    for raw in section:
        s = raw.strip()
        if not s or s.startswith("```") or s.startswith("---"):
            continue
        s = re.sub(r"^#{1,6}\s+", "", s)
        s = re.sub(r"^[-*+]\s+", "", s)
        s = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", s)
        s = re.sub(r"`([^`]+)`", r"\1", s)
        s = re.sub(r"[*_~]", "", s)
        s = re.sub(r"\s+", " ", s).strip()
        if s:
            if s[-1] not in ".!?":
                s += "."
            cleaned.append(s)
    return " ".join(cleaned)


def synthesize_wav(lib_path: str, text: str, output_path: str, seed: int = DEFAULT_SEED) -> int:
    if not text or not text.strip():
        raise ValueError("text must not be empty")
    lib = ctypes.CDLL(lib_path)
    lib.kanti_init.restype = ctypes.c_int
    lib.kanti_strerror.argtypes = [ctypes.c_int]
    lib.kanti_strerror.restype = ctypes.c_char_p
    lib.kanti_wav.argtypes = [
        ctypes.c_char_p,
        ctypes.c_uint32,
        ctypes.POINTER(ctypes.POINTER(ctypes.c_uint8)),
        ctypes.POINTER(ctypes.c_size_t),
    ]
    lib.kanti_wav.restype = ctypes.c_int
    lib.kanti_free.argtypes = [ctypes.c_void_p]
    lib.kanti_init()

    out_ptr = ctypes.POINTER(ctypes.c_uint8)()
    out_len = ctypes.c_size_t(0)
    err = lib.kanti_wav(
        text.encode("utf-8"),
        ctypes.c_uint32(seed),
        ctypes.byref(out_ptr),
        ctypes.byref(out_len),
    )
    if err != 0:
        raise RuntimeError(f"kanti error {err}: {lib.kanti_strerror(err).decode('utf-8')}")
    try:
        wav_bytes = ctypes.string_at(out_ptr, out_len.value)
    finally:
        lib.kanti_free(out_ptr)

    part = output_path + ".part"
    with open(part, "wb") as f:
        f.write(wav_bytes)
    os.replace(part, output_path)
    return (len(wav_bytes) - 44) // 2


def main():
    parser = argparse.ArgumentParser(description="Convert changelog markdown to Kanti Tiny WAV audio")
    parser.add_argument("--lib", required=True, help="Path to libkanti shared library")
    parser.add_argument("--changelog", default="CHANGELOG.md", help="Path to CHANGELOG.md")
    parser.add_argument("--text", default="", help="Direct text (overrides --changelog)")
    parser.add_argument("--output", default="changelog.wav", help="Output WAV path")
    parser.add_argument("--seed", type=int, default=DEFAULT_SEED, help="Deterministic seed")
    parser.add_argument("--github-output", default="", help="Path to GITHUB_OUTPUT file")
    args = parser.parse_args()

    if args.text.strip():
        spoken = args.text.strip()
    else:
        spoken = extract_latest_changelog(Path(args.changelog).read_text(encoding="utf-8"))

    samples = synthesize_wav(args.lib, spoken, args.output, args.seed)
    duration = round(samples / SAMPLE_RATE, 3)

    if args.github_output:
        with open(args.github_output, "a", encoding="utf-8") as gf:
            gf.write(f"wav_path={args.output}\n")
            gf.write(f"samples={samples}\n")
            gf.write(f"duration_seconds={duration}\n")

    print(f"Wrote {args.output} ({samples} samples, {duration}s)")


if __name__ == "__main__":
    main()
