#!/usr/bin/env python3
"""Minimal Wyoming client example: sends a synthesize request and writes a 24 kHz WAV."""
import json
import socket
import sys
import wave


def write_event(sock, ev_type, data=None):
    hdr = {"type": ev_type}
    db = json.dumps(data).encode() if data else b""
    if db:
        hdr["data_length"] = len(db)
    sock.sendall((json.dumps(hdr) + "\n").encode() + db)


def read_event(f):
    line = f.readline()
    if not line:
        return None
    hdr = json.loads(line.decode())
    data = json.loads(f.read(hdr["data_length"]).decode()) if hdr.get("data_length") else hdr.get("data", {})
    payload = f.read(hdr["payload_length"]) if hdr.get("payload_length") else b""
    return hdr["type"], data, payload


text = sys.argv[1] if len(sys.argv) > 1 else "Your coffee is ready."
out = sys.argv[2] if len(sys.argv) > 2 else "kanti.wav"
port = int(sys.argv[3]) if len(sys.argv) > 3 else 10200

with socket.create_connection(("127.0.0.1", port), timeout=15) as s:
    f = s.makefile("rb")
    write_event(s, "synthesize", {"text": text, "voice": {"name": "kanti-tiny"}})
    pcm = bytearray()
    while True:
        ev = read_event(f)
        if not ev or ev[0] == "audio-stop":
            break
        if ev[0] == "audio-chunk":
            pcm.extend(ev[2])

with wave.open(out, "wb") as wf:
    wf.setnchannels(1)
    wf.setsampwidth(2)
    wf.setframerate(24000)
    wf.writeframes(bytes(pcm))
print(f"Wrote {out} ({len(pcm) // 2} samples)")
