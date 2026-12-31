#!/usr/bin/env python3
"""Speaks the 50 reference sentences through a running LocalAI: test_localai.py http://localhost:8080"""

import io
import json
import pathlib
import sys
import urllib.error
import urllib.request
import wave

HERE = pathlib.Path(__file__).parent
BASE = sys.argv[1].rstrip("/")


def say(text):
    body = json.dumps({"model": "kanti-tiny", "input": text}).encode()
    request = urllib.request.Request(BASE + "/v1/audio/speech", body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=60) as answer:
        return answer.read()


expected = (HERE / "expected.txt").read_text().splitlines()
for number, text in enumerate((HERE / "sentences.txt").read_text().splitlines(), 1):
    with wave.open(io.BytesIO(say(text))) as sound:
        assert sound.getparams()[:3] == (1, 2, 24000), sound.getparams()
        pcm = sound.readframes(sound.getnframes())
    value = 0x811C9DC5
    for byte in pcm:
        value = (value ^ byte) * 16777619 & 0xFFFFFFFF
    got = f"{number} {len(pcm) // 2} {value}"
    assert got == expected[number - 1], f"{text}: got {got}, expected {expected[number - 1]}"

try:
    say("   ")
    sys.exit("text without words must be an error")
except urllib.error.HTTPError as error:
    print("empty text is refused:", error.code)
print(f"{number}/{len(expected)} sentences are exact")
