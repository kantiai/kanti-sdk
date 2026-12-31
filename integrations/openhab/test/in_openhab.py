#!/usr/bin/env python3
"""Speaks the 50 reference sentences through a running openHAB and compares every sample.

usage: in_openhab.py http://localhost:8080
The add-on must be in openHAB's addons folder. The sound goes to the browser sink, whose files this program fetches.
"""

import io
import json
import pathlib
import queue
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import wave

HERE = pathlib.Path(__file__).parent
BASE = sys.argv[1].rstrip("/")


def call(path, body=None):
    headers = {"Content-Type": "text/plain"} if body is not None else {}
    request = urllib.request.Request(BASE + path, None if body is None else body.encode(), headers)
    with urllib.request.urlopen(request, timeout=20) as answer:
        return answer.read()


def wait_for_voice(seconds):
    end = time.time() + seconds
    while time.time() < end:
        try:
            voices = json.loads(call("/rest/voice/voices"))
            if any(voice["id"] == "kantitts:tiny" for voice in voices):
                return voices
        except (urllib.error.URLError, ConnectionError, TimeoutError, ValueError):
            pass  # openHAB is still starting
        time.sleep(2)
    sys.exit("openHAB does not list the Kanti voice")


addresses = queue.Queue()


def listen():
    with urllib.request.urlopen(BASE + "/rest/events?topics=openhab/webaudio/playurl", timeout=600) as stream:
        addresses.put("listening")
        for line in stream:
            if line.startswith(b"data:"):
                event = json.loads(line[5:])
                if event.get("topic") == "openhab/webaudio/playurl":
                    addresses.put(json.loads(event["payload"]))


print("voices:", ", ".join(sorted(voice["id"] for voice in wait_for_voice(240))))
threading.Thread(target=listen, daemon=True).start()
addresses.get(timeout=30)
time.sleep(2)

expected = (HERE / "expected.txt").read_text().splitlines()
for number, text in enumerate((HERE / "sentences.txt").read_text().splitlines(), 1):
    call("/rest/voice/say?" + urllib.parse.urlencode({"voiceid": "kantitts:tiny", "sinkid": "webaudio"}), text)
    path = urllib.parse.urlparse(addresses.get(timeout=30)).path
    with wave.open(io.BytesIO(call(path))) as sound:
        assert sound.getparams()[:3] == (1, 2, 24000), sound.getparams()
        pcm = sound.readframes(sound.getnframes())
    value = 0x811C9DC5
    for byte in pcm:
        value = (value ^ byte) * 16777619 & 0xFFFFFFFF
    got = f"{number} {len(pcm) // 2} {value}"
    assert got == expected[number - 1], f"{text}: got {got}, expected {expected[number - 1]}"
print(f"{number}/{len(expected)} sentences are exact")
