#!/usr/bin/env python3
"""Sets up Kanti in a fresh, real Home Assistant and checks the 50 reference sentences.

python3 in_home_assistant.py HOME_ASSISTANT_URL KANTI_HOST sentences.txt expected.txt
"""
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def samples(wav: bytes) -> bytes:
    at = wav.index(b"data") + 8
    size = int.from_bytes(wav[at - 4:at], "little")
    return wav[at:at + size] if size < 0x7FFFFFFF else wav[at:]


def main():
    base, kanti_host, sentences_path, expected_path = sys.argv[1:]
    client = base + "/"
    token = None

    def call(path, body=None, form=False):
        headers = {"Authorization": f"Bearer {token}"} if token else {}
        data = None
        if body is not None:
            data = (urllib.parse.urlencode(body) if form else json.dumps(body)).encode()
            headers["Content-Type"] = "application/x-www-form-urlencoded" if form else "application/json"
        request = urllib.request.Request(base + path, data, headers)
        with urllib.request.urlopen(request, timeout=60) as answer:
            return answer.read()

    for _ in range(180):
        try:
            call("/api/onboarding")
            break
        except OSError:
            time.sleep(1)

    owner = {"client_id": client, "name": "Kanti", "username": "kanti", "password": "a-throwaway-house", "language": "en"}
    code = json.loads(call("/api/onboarding/users", owner))["auth_code"]
    token = json.loads(call("/auth/token", {"grant_type": "authorization_code", "code": code, "client_id": client}, form=True))["access_token"]
    print("Home Assistant", json.loads(call("/api/config"))["version"])

    flow = json.loads(call("/api/config/config_entries/flow", {"handler": "wyoming"}))
    done = json.loads(call(f"/api/config/config_entries/flow/{flow['flow_id']}", {"host": kanti_host, "port": 10200}))
    assert done["type"] == "create_entry" and done["title"] == "kanti-tiny", done

    for _ in range(30):
        voices = [s["entity_id"] for s in json.loads(call("/api/states")) if s["entity_id"].startswith("tts.kanti")]
        if voices:
            break
        time.sleep(1)
    print("voice", voices)

    wav = {"preferred_format": "wav", "preferred_sample_rate": 24000, "preferred_sample_channels": 1, "preferred_sample_bytes": 2}
    with open(sentences_path, encoding="utf-8") as a, open(expected_path, encoding="utf-8") as b:
        lines = list(zip(a.read().splitlines(), b.read().splitlines()))
    assert len(lines) == 50
    for text, want in lines:
        number, count, sound = map(int, want.split())
        path = json.loads(call("/api/tts_get_url", {"engine_id": voices[0], "message": text, "cache": False, "options": wav}))["path"]
        pcm = samples(call(path))
        assert len(pcm) == count * 2 and fnv1a(pcm) == sound, f"sentence {number} differs"
    print("Home Assistant: 50 of 50 sentences match sample for sample")


if __name__ == "__main__":
    main()
