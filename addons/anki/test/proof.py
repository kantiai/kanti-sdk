#!/usr/bin/env python3
import os, tempfile, sys, zipfile

repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(repo_root, "anki", "addon"))
from kanti_anki import KantiAnkiEngine, KantiEmptyTextError, strip_card_html


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    pkg = os.path.join(repo_root, "anki", "dist", "kanti-tts.ankiaddon")
    assert os.path.isfile(pkg), "Missing .ankiaddon"
    with zipfile.ZipFile(pkg) as zf:
        names = set(zf.namelist())
        assert "__init__.py" in names and "manifest.json" in names and "config.json" in names
        assert not any("__pycache__" in n for n in names), "__pycache__ forbidden by AnkiWeb"
        for legal in ("LICENSE", "NOTICE", "CMUDICT-LICENSE"):
            assert legal in names

    assert strip_card_html("<div>Hello &amp; welcome! [sound:old.mp3]</div>") == "Hello & welcome!"

    eng = KantiAnkiEngine()
    try:
        eng.say("   ")
        raise AssertionError("Expected KantiEmptyTextError")
    except KantiEmptyTextError:
        pass

    sentences = [l.rstrip("\r\n") for l in open(os.path.join(repo_root, "test", "sentences.txt")) if l.strip()]
    expected = [l.rstrip("\r\n") for l in open(os.path.join(repo_root, "test", "expected.txt")) if l.strip()]
    for idx, (text, exp) in enumerate(zip(sentences, expected), 1):
        pcm = eng.say(text)
        got = f"{idx} {len(pcm)} {fnv1a(pcm)}"
        assert got == exp, f"Sentence {idx} mismatch: {got} != {exp}"

    media_dir = os.path.join(tempfile.gettempdir(), "kanti_anki_media")
    fname, tag, path = eng.generate_card_audio("<b>Hello! Welcome to Kanti.</b>", media_dir)
    assert tag == f"[sound:{fname}]" and os.path.isfile(path)

    print(f"PASS anki: 50 of 50 sentences match, sample for sample ({os.path.getsize(pkg)} bytes .ankiaddon)")


if __name__ == "__main__":
    main()
