#!/usr/bin/env python3
"""Wyoming protocol TTS server for Home Assistant powered by Kanti Tiny (libkanti)."""
import argparse
import ctypes
import json
import os
import signal
import socket
import socketserver
import sys
import threading
import urllib.request
from pathlib import Path

SAMPLE_RATE = 24000
SAMPLE_WIDTH = 2
CHANNELS = 1
DEFAULT_SEED = 0x5EED1234


def find_libkanti() -> str:
    env_path = os.environ.get("KANTI_LIB")
    if env_path and os.path.exists(env_path):
        return env_path
    here = Path(__file__).resolve().parent
    candidates = [
        here.parent / "c" / "build" / "libkanti.dylib",
        here.parent / "c" / "build" / "libkanti.so",
        Path("/usr/local/lib/libkanti.dylib"),
        Path("/usr/local/lib/libkanti.so.1"),
        Path("/usr/local/lib/libkanti.so"),
        Path("/usr/lib/libkanti.so.1"),
    ]
    for p in candidates:
        if p.exists():
            return str(p)
    return "libkanti.so.1" if sys.platform.startswith("linux") else "libkanti.dylib"


STREAM_CB_TYPE = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.POINTER(ctypes.c_int16), ctypes.c_size_t, ctypes.c_void_p)


class KantiEngine:
    def __init__(self, lib_path: str):
        self.lib = ctypes.CDLL(lib_path)
        self.lib.kanti_version.restype = ctypes.c_char_p
        self.lib.kanti_init.restype = ctypes.c_int
        self.lib.kanti_strerror.argtypes = [ctypes.c_int]
        self.lib.kanti_strerror.restype = ctypes.c_char_p
        self.lib.kanti_stream.argtypes = [ctypes.c_char_p, ctypes.c_uint32, STREAM_CB_TYPE, ctypes.c_void_p]
        self.lib.kanti_stream.restype = ctypes.c_int
        self.lib.kanti_init()
        self.version = self.lib.kanti_version().decode("utf-8")

    def stream(self, text: str, on_chunk, seed: int = DEFAULT_SEED) -> int:
        if not text or not text.strip():
            raise ValueError("text must not be empty")
        err_holder = []

        def _cb(pcm_ptr, count, _user):
            try:
                raw = ctypes.string_at(pcm_ptr, count * 2)
                cont = on_chunk(raw)
                return 0 if (cont is None or cont) else 1
            except Exception as exc:
                err_holder.append(exc)
                return 1

        c_cb = STREAM_CB_TYPE(_cb)
        r = self.lib.kanti_stream(text.encode("utf-8"), ctypes.c_uint32(seed), c_cb, None)
        if err_holder:
            raise err_holder[0]
        if r < 0:
            msg = self.lib.kanti_strerror(r).decode("utf-8")
            raise RuntimeError(f"kanti error {r}: {msg}")
        return r


def read_event(rfile):
    line = rfile.readline()
    if not line:
        return None
    header = json.loads(line.decode("utf-8"))
    data = header.get("data", {})
    data_len = int(header.get("data_length", 0))
    if data_len > 0:
        raw_data = rfile.read(data_len)
        if len(raw_data) < data_len:
            return None
        data = json.loads(raw_data.decode("utf-8"))
    payload_len = int(header.get("payload_length", 0))
    payload = b""
    if payload_len > 0:
        payload = rfile.read(payload_len)
        if len(payload) < payload_len:
            return None
    return header["type"], data, payload


def write_event(wfile, event_type: str, data: dict | None = None, payload: bytes = b""):
    header = {"type": event_type}
    data_bytes = b""
    if data:
        data_bytes = json.dumps(data, separators=(",", ":")).encode("utf-8")
        header["data_length"] = len(data_bytes)
    if payload:
        header["payload_length"] = len(payload)
    line = (json.dumps(header, separators=(",", ":")) + "\n").encode("utf-8")
    wfile.write(line)
    if data_bytes:
        wfile.write(data_bytes)
    if payload:
        wfile.write(payload)
    wfile.flush()


class WyomingHandler(socketserver.StreamRequestHandler):
    def handle(self):
        engine: KantiEngine = self.server.engine
        stream_buf: list[str] = []
        while True:
            ev = read_event(self.rfile)
            if ev is None:
                break
            ev_type, data, _payload = ev
            if ev_type == "describe":
                info = {
                    "tts": [
                        {
                            "name": "kanti-tiny",
                            "description": "Kanti Tiny English text to speech in 251 KB, engine included",
                            "attribution": {"name": "Kanti AI", "url": "https://kantiai.com"},
                            "installed": True,
                            "version": engine.version,
                            "voices": [
                                {
                                    "name": "kanti-tiny",
                                    "description": "Kanti Tiny (24 kHz English)",
                                    "attribution": {"name": "Kanti AI", "url": "https://kantiai.com"},
                                    "installed": True,
                                    "version": engine.version,
                                    "languages": ["en", "en-US"],
                                }
                            ],
                        }
                    ]
                }
                write_event(self.wfile, "info", info)
            elif ev_type == "synthesize":
                text = (data or {}).get("text", "")
                self._synthesize_and_send(engine, text)
            elif ev_type == "synthesize-start":
                stream_buf = []
            elif ev_type == "synthesize-chunk":
                chunk_text = (data or {}).get("text", "")
                if chunk_text:
                    stream_buf.append(chunk_text)
            elif ev_type == "synthesize-stop":
                self._synthesize_and_send(engine, "".join(stream_buf))
                stream_buf = []
                write_event(self.wfile, "synthesize-stopped", {})

    def _synthesize_and_send(self, engine: KantiEngine, text: str):
        if not text or not text.strip():
            write_event(self.wfile, "error", {"text": "text must not be empty", "code": "empty_text"})
            return
        audio_fmt = {"rate": SAMPLE_RATE, "width": SAMPLE_WIDTH, "channels": CHANNELS}
        write_event(self.wfile, "audio-start", audio_fmt)

        # Group 192-sample engine hops into ~2048-sample (85 ms) Wyoming chunks for low overhead
        pending = bytearray()

        def flush():
            if pending:
                write_event(self.wfile, "audio-chunk", audio_fmt, bytes(pending))
                pending.clear()

        def on_chunk(raw: bytes):
            pending.extend(raw)
            if len(pending) >= 4096:
                flush()
            return True

        try:
            engine.stream(text, on_chunk)
            flush()
        finally:
            write_event(self.wfile, "audio-stop", {})


class ReusableTCPServer(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


def announce(port: int):
    """Inside a Home Assistant app: tells Home Assistant that the voice is ready, so it offers to add it."""
    token = os.environ.get("SUPERVISOR_TOKEN")
    if not token:
        return
    body = {"service": "wyoming", "config": {"uri": f"tcp://{socket.gethostname()}:{port}"}}
    request = urllib.request.Request(
        "http://supervisor/discovery",
        json.dumps(body).encode("utf-8"),
        {"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=30):
            print("Home Assistant has found the voice", flush=True)
    except OSError as error:
        print(f"Home Assistant did not answer ({error}). Add the Wyoming Protocol integration by hand.", flush=True)


def main():
    parser = argparse.ArgumentParser(description="Wyoming TTS server for Kanti Tiny")
    parser.add_argument("--host", default="127.0.0.1", help="Bind host (default 127.0.0.1)")
    parser.add_argument("--port", type=int, default=10200, help="Bind port (default 10200)")
    parser.add_argument("--lib", default=None, help="Path to libkanti shared library")
    args = parser.parse_args()

    engine = KantiEngine(args.lib or find_libkanti())
    srv = ReusableTCPServer((args.host, args.port), WyomingHandler)
    srv.engine = engine
    bound_host, bound_port = srv.server_address

    def _stop(_signum, _frame):
        threading.Thread(target=srv.shutdown, daemon=True).start()

    signal.signal(signal.SIGINT, _stop)
    signal.signal(signal.SIGTERM, _stop)

    print(f"kanti-wyoming listening on tcp://{bound_host}:{bound_port}", flush=True)
    threading.Thread(target=announce, args=(bound_port,), daemon=True).start()
    try:
        srv.serve_forever()
    finally:
        srv.server_close()


if __name__ == "__main__":
    main()
