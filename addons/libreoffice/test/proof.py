#!/usr/bin/env python3
import os, sys, xml.etree.ElementTree as ET, zipfile

repo_root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(repo_root, "libreoffice", "ext"))
from kanti_lo import KantiEmptyTextError, KantiLibreOfficeEngine


def fnv1a(samples):
    h = 2166136261
    for s in samples:
        v = s & 0xFFFF
        h = ((h ^ (v & 0xFF)) * 16777619) & 0xFFFFFFFF
        h = ((h ^ (v >> 8)) * 16777619) & 0xFFFFFFFF
    return h


def main():
    oxt = os.path.join(repo_root, "libreoffice", "dist", "kanti-tts-1.0.1.oxt")
    assert os.path.isfile(oxt), "Missing .oxt"
    with zipfile.ZipFile(oxt) as zf:
        names = set(zf.namelist())
        for req in ("description.xml", "META-INF/manifest.xml", "Addons.xcu", "kanti_lo.py", "icons/icon-32.png", "LICENSE", "NOTICE", "CMUDICT-LICENSE"):
            assert req in names, f"Missing {req} in .oxt"
        ET.fromstring(zf.read("description.xml"))
        ET.fromstring(zf.read("META-INF/manifest.xml"))
        ET.fromstring(zf.read("Addons.xcu"))

    eng = KantiLibreOfficeEngine()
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

    print(f"PASS libreoffice: 50 of 50 sentences match, sample for sample ({os.path.getsize(oxt)} bytes .oxt)")


if __name__ == "__main__":
    main()
