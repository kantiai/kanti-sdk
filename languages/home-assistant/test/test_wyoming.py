#!/usr/bin/env python3
"""Integration test for kanti_wyoming.py over localhost TCP."""
import http.server
import json
import os
import re
import signal
import socket
import subprocess
import sys
import threading


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def write_event(sock, ev_type, data=None):
    hdr = {"type": ev_type}
    db = json.dumps(data).encode("utf-8") if data else b""
    if db:
        hdr["data_length"] = len(db)
    sock.sendall((json.dumps(hdr) + "\n").encode("utf-8") + db)


def read_event(f):
    line = f.readline()
    if not line:
        return None
    hdr = json.loads(line.decode("utf-8"))
    data = json.loads(f.read(hdr["data_length"]).decode("utf-8")) if hdr.get("data_length") else hdr.get("data", {})
    payload = f.read(hdr["payload_length"]) if hdr.get("payload_length") else b""
    return hdr["type"], data, payload


class Supervisor(http.server.BaseHTTPRequestHandler):
    """Stands in for the Home Assistant Supervisor, reached as a proxy for http://supervisor/."""

    heard = []

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.heard.append((self.path, self.headers["Authorization"], body))
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'{"result": "ok", "data": {"uuid": "1"}}')

    def log_message(self, *_args):
        pass


def main():
    server_script = sys.argv[1]
    lib_path = sys.argv[2]
    sent_path = sys.argv[3]
    exp_path = sys.argv[4]

    supervisor = http.server.HTTPServer(("127.0.0.1", 0), Supervisor)
    threading.Thread(target=supervisor.serve_forever, daemon=True).start()

    proc = subprocess.Popen(
        [sys.executable, server_script, "--host", "127.0.0.1", "--port", "0", "--lib", lib_path],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        env={**os.environ, "SUPERVISOR_TOKEN": "secret", "http_proxy": f"http://127.0.0.1:{supervisor.server_port}"},
    )
    try:
        line = proc.stdout.readline()
        m = re.search(r":(\d+)", line)
        if not m:
            proc.kill()
            sys.exit(f"the server did not start: {line!r}\n{proc.communicate()[1]}")
        port = int(m.group(1))

        # Home Assistant is told where the voice is
        assert proc.stdout.readline().startswith("Home Assistant has found the voice")
        [(path, auth, body)] = Supervisor.heard
        assert path == "http://supervisor/discovery" and auth == "Bearer secret" and body["service"] == "wyoming"
        assert body["config"]["uri"] == f"tcp://{socket.gethostname()}:{port}"

        with socket.create_connection(("127.0.0.1", port), timeout=30) as s:
            f = s.makefile("rb")

            # 1) describe -> info
            write_event(s, "describe")
            ev_type, data, _ = read_event(f)
            assert ev_type == "info"
            assert data["tts"][0]["name"] == "kanti-tiny"
            assert data["tts"][0]["voices"][0]["name"] == "kanti-tiny"

            # 2) empty text -> error event
            write_event(s, "synthesize", {"text": "   "})
            ev_type, data, _ = read_event(f)
            assert ev_type == "error" and data["code"] == "empty_text"

            # 3) 50 reference sentences
            with open(sent_path, "r", encoding="utf-8") as fs, open(exp_path, "r", encoding="utf-8") as fe:
                sentences = [l.rstrip("\r\n") for l in fs]
                expected = [tuple(map(int, l.split())) for l in fe]

            assert len(sentences) == 50 and len(expected) == 50

            for text, (idx, exp_n, exp_h) in zip(sentences, expected):
                write_event(s, "synthesize", {"text": text, "voice": {"name": "kanti-tiny"}})
                ev_type, data, _ = read_event(f)
                assert ev_type == "audio-start" and data["rate"] == 24000 and data["width"] == 2 and data["channels"] == 1
                pcm = bytearray()
                while True:
                    ev_type, data, payload = read_event(f)
                    if ev_type == "audio-chunk":
                        pcm.extend(payload)
                    elif ev_type == "audio-stop":
                        break
                    else:
                        raise AssertionError(f"unexpected event {ev_type}")
                assert len(pcm) == exp_n * 2 and fnv1a(bytes(pcm)) == exp_h, f"wyoming mismatch line {idx}"

        print("kanti-wyoming: 50 of 50 sentences match sample for sample")
    finally:
        proc.send_signal(signal.SIGTERM)
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()


if __name__ == "__main__":
    main()
