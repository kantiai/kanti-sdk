"""Makes lines on a thread of its own and plays them on the channel "kanti"."""
import ctypes
import io
import math
import os
import platform
import re
import sys
import wave
from concurrent.futures import ThreadPoolExecutor

import renpy

RATE, SEED = 24000, 0x5EED1234
SINK = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p)


def library():
    name = {"darwin": "libkanti.dylib", "win32": "kanti.dll"}.get(sys.platform, "libkanti.so")
    if renpy.emscripten or renpy.mobile or (name == "libkanti.so" and platform.machine() != "x86_64"):
        return None
    lib = ctypes.CDLL(os.path.join(os.path.dirname(os.path.abspath(__file__)), "bin", name))
    lib.voice_render.argtypes = ctypes.c_char_p, ctypes.c_uint32, SINK, ctypes.c_void_p
    return lib


class Talker:
    def __init__(self):
        self.lib = library()
        self.worker = ThreadPoolExecutor(1, thread_name_prefix="kanti")
        self.pending = self.samples = self.who = None
        self.started = False

    def render(self, text, seed):
        data = bytearray()
        sink = SINK(lambda samples, n, user: data.extend(ctypes.string_at(samples, 2 * n)))
        if self.lib.voice_render(text.encode(), seed, sink, None):
            return None
        out = io.BytesIO()
        with wave.open(out, "wb") as f:
            f.setparams((1, 2, RATE, 0, "NONE", ""))
            f.writeframes(data)
        return out.getvalue(), memoryview(bytes(data)).cast("h")

    def speak(self, text, reading=0, who=None):
        """Says a line of English text. A new line replaces the old one. Without the library, as on a phone, it stays silent."""
        self.stop()
        if self.lib and re.search("[A-Za-z0-9]", text):
            self.who = who
            self.pending = self.worker.submit(self.render, text.replace("\0", " "), reading or SEED)

    def stop(self):
        if self.pending:
            self.pending.cancel()
        self.pending = self.samples = self.who = None
        self.started = False
        renpy.exports.music.stop(channel="kanti", fadeout=0)

    def speaking(self):
        return self.pending is not None or self.samples is not None

    def update(self):
        if self.pending and self.pending.done():
            line, self.pending = self.pending.result(), None
            if line:
                wav, self.samples = line
                renpy.exports.music.play(renpy.audio.audio.AudioData(wav, "kanti.wav"), channel="kanti", loop=False)
        elif self.samples is not None:
            playing = renpy.exports.music.get_pos("kanti") is not None
            if self.started and not playing:
                self.samples = self.who = None
            self.started = playing

    def loudness(self, who=None):
        """How loud the voice is right now, from 0 to 1. With a name, only while that character speaks."""
        at = renpy.exports.music.get_pos("kanti") if self.samples is not None and who in (None, self.who) else None
        block = self.samples[int(at * RATE):int(at * RATE) + 480] if at is not None else ()
        return min(1, 6 * math.sqrt(sum(x * x for x in block) / len(block)) / 32768) if len(block) else 0

    def talks(self, event, what=None, reading=0, who=None, **ignored):
        """A character callback. Speaks the line that is shown and stops when it is gone."""
        if event == "begin" and not renpy.exports.is_skipping():
            line = (what or "").rpartition("{fast}")[2]
            line = renpy.exports.filter_text_tags(line, allow=[]).replace("{{", "{").replace("[[", "[")
            self.speak(line, reading, who)
        elif event == "end":
            self.stop()
