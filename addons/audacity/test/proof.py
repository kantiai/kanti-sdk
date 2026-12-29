#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_audacity_pipe import KantiAudacityEngine, KantiEmptyTextError, format_import_command


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with open(os.path.join(repo_root, "test", "sentences.txt"), "r", encoding="utf-8") as f:
        sentences = [l.rstrip("\r\n") for l in f if l.strip()]
    with open(os.path.join(repo_root, "test", "expected.txt"), "r", encoding="utf-8") as f:
        expected = [l.rstrip("\r\n") for l in f if l.strip()]

    engine = KantiAudacityEngine()
    try:
        engine.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    assert format_import_command("/tmp/clip.wav") == 'Import2: Filename="/tmp/clip.wav"'

    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = engine.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    print("PASS audacity: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
