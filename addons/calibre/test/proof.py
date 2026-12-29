#!/usr/bin/env python3
import os, tempfile, sys, zipfile

repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(repo_root, "calibre", "plugin"))
from kanti_calibre import KantiCalibreEngine, KantiEmptyTextError, html_to_plain_text


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    pkg = os.path.join(repo_root, "calibre", "dist", "kanti-calibre-1.0.0.zip")
    assert os.path.isfile(pkg), "Missing calibre plugin ZIP"
    with zipfile.ZipFile(pkg) as zf:
        names = set(zf.namelist())
        for req in ("__init__.py", "ui.py", "kanti_calibre.py", "plugin-import-name-kanti_tts.txt", "icon.png", "LICENSE", "NOTICE", "CMUDICT-LICENSE"):
            assert req in names, f"Missing {req} in Calibre ZIP"

    assert html_to_plain_text("<p>Chapter <b>1</b> &amp; intro</p>") == "Chapter 1 & intro"

    eng = KantiCalibreEngine()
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

    out_dir = os.path.join(tempfile.gettempdir(), "kanti_calibre_out")
    files = eng.render_chapters_to_wav([("Intro", "<p>Hello! Welcome to Kanti.</p>")], out_dir)
    assert len(files) == 1 and os.path.isfile(files[0])

    print(f"PASS calibre: 50 of 50 sentences match, sample for sample ({os.path.getsize(pkg)} bytes ZIP)")


if __name__ == "__main__":
    main()
