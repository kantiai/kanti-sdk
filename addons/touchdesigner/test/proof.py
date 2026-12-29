#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_td import KantiEmptyTextError, KantiTouchDesigner


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


class _MockChan:
    def __init__(self, name):
        self.name = name
        self.vals = []


class _MockScriptOp:
    def __init__(self):
        self.rate = 0
        self.numSamples = 0
        self.chans = []

    def clear(self):
        self.chans = []

    def appendChan(self, name):
        c = _MockChan(name)
        self.chans.append(c)
        return c


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with open(os.path.join(repo_root, "test", "sentences.txt"), "r", encoding="utf-8") as f:
        sentences = [l.rstrip("\r\n") for l in f if l.strip()]
    with open(os.path.join(repo_root, "test", "expected.txt"), "r", encoding="utf-8") as f:
        expected = [l.rstrip("\r\n") for l in f if l.strip()]

    td = KantiTouchDesigner()
    try:
        td.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = td.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    op = _MockScriptOp()
    floats = td.say_floats(sentences[12])
    ch = td.fill_script_chop(op, floats)
    assert op.rate == 24000 and op.numSamples == 47232 and len(ch.vals) == 47232

    print("PASS touchdesigner: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
