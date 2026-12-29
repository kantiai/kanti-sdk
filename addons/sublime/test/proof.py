#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_engine import KantiEngine, KantiEmptyTextError, SAMPLE_RATE, DEFAULT_SEED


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

    assert len(sentences) == 50 and len(expected) == 50

    engine = KantiEngine()
    assert engine.sample_rate == SAMPLE_RATE
    assert engine.default_seed == DEFAULT_SEED

    try:
        engine.say("   \n\t ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = engine.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    wav = engine.say_wav(sentences[12])
    assert wav[:4] == b"RIFF" and wav[8:12] == b"WAVE"

    streamed = []
    engine.stream(sentences[12], lambda chunk: streamed.extend(chunk))
    assert len(streamed) == 47232

    print("PASS sublime: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
