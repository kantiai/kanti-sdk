#!/usr/bin/env python3
"""Speaks the 50 reference sentences through a fresh, real Open WebUI that is set to use kanti-server.

python3 in_open_webui.py OPEN_WEBUI_URL sentences.txt expected.txt
"""
import json
import sys
import time
import urllib.request


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def main():
    base, sentences_path, expected_path = sys.argv[1:]
    token = None

    def call(path, body=None):
        headers = {"Content-Type": "application/json"}
        if token:
            headers["Authorization"] = f"Bearer {token}"
        data = json.dumps(body).encode() if body is not None else None
        with urllib.request.urlopen(urllib.request.Request(base + path, data, headers), timeout=60) as answer:
            return answer.read()

    for _ in range(300):
        try:
            print("Open WebUI", json.loads(call("/api/version"))["version"])
            break
        except (OSError, ValueError):
            time.sleep(1)

    person = {"name": "Kanti", "email": "kanti@example.com", "password": "a-throwaway-chat"}
    token = json.loads(call("/api/v1/auths/signup", person))["token"]

    with open(sentences_path, encoding="utf-8") as a, open(expected_path, encoding="utf-8") as b:
        lines = list(zip(a.read().splitlines(), b.read().splitlines()))
    assert len(lines) == 50
    for text, want in lines:
        number, count, sound = map(int, want.split())
        wav = call("/api/v1/audio/speech", {"input": text, "model": "kanti-tiny", "voice": "kanti-tiny"})
        assert wav[:4] == b"RIFF", f"sentence {number} came back as {wav[:4]!r}, not as WAV"
        pcm = wav[44:]
        assert len(pcm) == count * 2 and fnv1a(pcm) == sound, f"sentence {number} differs"
    print("Open WebUI: 50 of 50 sentences match sample for sample")


if __name__ == "__main__":
    main()
