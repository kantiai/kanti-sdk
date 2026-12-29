#!/usr/bin/env python3
"""Test GitHub Action changelog parser and 50-sentence sample-for-sample synthesis."""
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import changelog_to_speech as cts


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def main():
    lib_path = sys.argv[1]
    sent_path = sys.argv[2]
    exp_path = sys.argv[3]

    # 1) Changelog extraction check
    sample_md = (Path(__file__).resolve().parent.parent / "example" / "CHANGELOG.md").read_text(encoding="utf-8")
    spoken = cts.extract_latest_changelog(sample_md)
    assert "Release 1.0.0" in spoken and "libkanti" in spoken and "https://" not in spoken

    out_wav = str(Path(__file__).resolve().parent / ".action_test.wav")
    try:
        samples = cts.synthesize_wav(lib_path, spoken, out_wav)
        assert samples > 24000

        # 2) 50 reference sentences
        with open(sent_path, "r", encoding="utf-8") as fs, open(exp_path, "r", encoding="utf-8") as fe:
            sentences = [l.rstrip("\r\n") for l in fs]
            expected = [tuple(map(int, l.split())) for l in fe]
        assert len(sentences) == 50 and len(expected) == 50

        for text, (idx, exp_n, exp_h) in zip(sentences, expected):
            n = cts.synthesize_wav(lib_path, text, out_wav)
            data = Path(out_wav).read_bytes()
            assert n == exp_n and len(data) == 44 + exp_n * 2 and data[:4] == b"RIFF"
            assert fnv1a(data[44:]) == exp_h, f"github-action mismatch line {idx}"

        print("kanti-github-action: 50 of 50 sentences match sample for sample (changelog parser + WAV)")
    finally:
        if os.path.exists(out_wav):
            os.unlink(out_wav)


if __name__ == "__main__":
    main()
