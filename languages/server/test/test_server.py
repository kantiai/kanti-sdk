#!/usr/bin/env python3
"""Integration test for kanti-server over localhost HTTP."""
import http.client
import json
import re
import signal
import subprocess
import sys
import time


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def request(port: int, method: str, path: str, body: dict | None = None):
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=30)
    headers = {}
    payload = None
    if body is not None:
        payload = json.dumps(body).encode("utf-8")
        headers["Content-Type"] = "application/json"
    conn.request(method, path, body=payload, headers=headers)
    resp = conn.getresponse()
    data = resp.read()
    hdrs = dict(resp.getheaders())
    status = resp.status
    conn.close()
    return status, hdrs, data


def main():
    binary = sys.argv[1]
    sent_path = sys.argv[2]
    exp_path = sys.argv[3]

    proc = subprocess.Popen(
        [binary, "--host", "127.0.0.1", "--port", "0"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    try:
        line = proc.stdout.readline()
        m = re.search(r":(\d+)", line)
        if not m:
            proc.kill()
            sys.exit(f"the server did not start: {line!r}\n{proc.communicate()[1]}")
        port = int(m.group(1))

        # Health & models
        st, _, data = request(port, "GET", "/health")
        assert st == 200 and json.loads(data)["sample_rate"] == 24000
        st, _, data = request(port, "GET", "/v1/models")
        assert st == 200 and json.loads(data)["data"][0]["id"] == "kanti-tiny"

        # The page in the browser
        st, hdrs, data = request(port, "GET", "/")
        assert st == 200 and hdrs["Content-Type"].startswith("text/html") and b"v1/audio/speech" in data

        # Empty input -> 400
        st, _, _ = request(port, "POST", "/v1/audio/speech", {"input": "   ", "response_format": "wav"})
        assert st == 400, f"expected 400 for empty input, got {st}"

        with open(sent_path, "r", encoding="utf-8") as fs, open(exp_path, "r", encoding="utf-8") as fe:
            sentences = [l.rstrip("\r\n") for l in fs]
            expected = [tuple(map(int, l.split())) for l in fe]

        assert len(sentences) == 50 and len(expected) == 50

        for text, (idx, exp_n, exp_h) in zip(sentences, expected):
            # 1) Streaming PCM
            st, hdrs, pcm = request(
                port,
                "POST",
                "/v1/audio/speech",
                {"model": "kanti-tiny", "voice": "kanti-tiny", "input": text, "response_format": "pcm", "stream": True},
            )
            assert st == 200, f"stream pcm line {idx} status {st}"
            assert hdrs.get("Transfer-Encoding") == "chunked"
            assert len(pcm) == exp_n * 2 and fnv1a(pcm) == exp_h, f"stream pcm mismatch line {idx}"

            # 2) Buffered WAV
            st, _, wav = request(
                port,
                "POST",
                "/v1/audio/speech",
                {"model": "kanti-tiny", "voice": "kanti-tiny", "input": text, "response_format": "wav"},
            )
            assert st == 200 and wav[:4] == b"RIFF" and len(wav) == 44 + exp_n * 2
            assert fnv1a(wav[44:]) == exp_h, f"wav mismatch line {idx}"

        print("kanti-server: 50 of 50 sentences match sample for sample (streaming PCM + WAV)")
    finally:
        proc.send_signal(signal.SIGTERM)
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()


if __name__ == "__main__":
    main()
