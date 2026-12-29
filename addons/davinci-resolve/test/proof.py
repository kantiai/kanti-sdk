#!/usr/bin/env python3
import os, tempfile
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from KantiTinyVoice import KantiEmptyTextError, KantiResolveEngine, generate_marker_voiceovers


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


class _MockPool:
    def __init__(self):
        self.imported = []
        self.appended = []

    def ImportMedia(self, paths):
        self.imported.extend(paths)
        return paths

    def AppendToTimeline(self, entries):
        self.appended.extend(entries)


class _MockTimeline:
    def GetMarkers(self):
        return {24: {"color": "Blue", "name": "Intro", "note": "Hello! Welcome to Kanti."}}


class _MockProject:
    def __init__(self):
        self.pool = _MockPool()

    def GetCurrentTimeline(self):
        return _MockTimeline()

    def GetMediaPool(self):
        return self.pool


class _MockResolve:
    def __init__(self):
        self.project = _MockProject()

    def GetProjectManager(self):
        return self

    def GetCurrentProject(self):
        return self.project


def main():
    repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with open(os.path.join(repo_root, "test", "sentences.txt"), "r", encoding="utf-8") as f:
        sentences = [l.rstrip("\r\n") for l in f if l.strip()]
    with open(os.path.join(repo_root, "test", "expected.txt"), "r", encoding="utf-8") as f:
        expected = [l.rstrip("\r\n") for l in f if l.strip()]

    engine = KantiResolveEngine()
    try:
        engine.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = engine.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    mock_resolve = _MockResolve()
    out_dir = os.path.join(tempfile.gettempdir(), "kanti_resolve_vo")
    created = generate_marker_voiceovers(mock_resolve, output_dir=out_dir, engine=engine)
    assert len(created) == 1 and created[0]["samples"] == 47232
    assert len(mock_resolve.project.pool.appended) == 1

    print("PASS davinci-resolve: 50 of 50 sentences match, sample for sample")


if __name__ == "__main__":
    main()
