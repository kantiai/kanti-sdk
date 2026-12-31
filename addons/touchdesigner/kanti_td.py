"""Kanti Voice for TouchDesigner. SPDX-License-Identifier: Apache-2.0

In the Textport:   import runpy; runpy.run_path(r"PATH/kanti_td.py")
builds the component /project1/kanti. After that, from anywhere:   op.Kanti.Say("Doors open in five minutes.")
"""
import ctypes
import os
import platform
import queue
import re
import threading

import numpy as np

RATE, SEED = 24000, 0x5EED1234


def library():
    machine = platform.machine().lower()
    arm = machine in ("arm64", "aarch64")
    folder, name = {
        "Darwin": ("darwin-arm64" if arm else "darwin-x86_64", "libkanti.dylib"),
        "Windows": ("windows-x86_64", "kanti.dll"),
    }.get(platform.system(), ("linux-aarch64" if arm else "linux-x86_64", "libkanti.so"))
    return os.path.join(os.path.dirname(os.path.abspath(__file__)), "native", folder, name)


def sentences(text):
    parts = re.split(r"(?<=[.!?])(?<!\bDr\.)(?<!\bMr\.)(?<!\bMs\.)(?<!\bSt\.)(?<!\bMrs\.)(?<!\bProf\.)(?<!\bvs\.)\s+(?=[\"'(]*[A-Z0-9])", text)
    return [s for s in (" ".join(p.split()) for p in parts) if re.search(r"\w", s)]


class Voice:
    """Makes the sound on its own thread, one sentence at a time, so that no frame waits for it."""

    def __init__(self):
        self.lib = ctypes.CDLL(library())
        self.lib.kanti_say_pcm.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_int16))]
        self.lib.kanti_free.argtypes = [ctypes.c_void_p]
        self.lib.kanti_init()
        self.lock = threading.Lock()
        self.jobs = queue.Queue()
        self.turn = 0
        self.ready = []  # sound that has not been played yet
        self.line = ""
        threading.Thread(target=self._work, daemon=True).start()

    def pcm(self, text):
        out = ctypes.POINTER(ctypes.c_int16)()
        n = self.lib.kanti_say_pcm(text.encode(), SEED, ctypes.byref(out))
        if n <= 0:
            raise ValueError("nothing to say")
        try:
            return np.ctypeslib.as_array(out, (n,)).copy()
        finally:
            self.lib.kanti_free(out)

    def _work(self):
        while True:
            turn, text = self.jobs.get()
            if turn != self.turn:
                continue
            sound = self.pcm(text).astype(np.float32) / 32768
            with self.lock:
                if turn == self.turn:
                    self.ready.append([text, sound])

    def say(self, text):
        self.stop()
        for s in sentences(str(text)):
            self.jobs.put((self.turn, s))

    def stop(self):
        with self.lock:
            self.turn += 1
            self.ready.clear()
            self.line = ""

    def take(self, n):
        """The next n samples. Silence when there is nothing to say."""
        block = np.zeros(n, np.float32)
        at = 0
        with self.lock:
            while at < n and self.ready:
                text, sound = self.ready[0]
                self.line = text
                part = sound[: n - at]
                block[at : at + len(part)] = part
                at += len(part)
                if len(part) == len(sound):
                    self.ready.pop(0)
                else:
                    self.ready[0][1] = sound[len(part) :]
            if not at:
                self.line = ""
        return block


EXTENSION = '''
import importlib.util
spec = importlib.util.spec_from_file_location("kanti_td", {path!r})
kanti_td = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kanti_td)

class KantiExt:
    def __init__(self, ownerComp):
        self.Voice = kanti_td.Voice()
    def Say(self, text): self.Voice.say(text)
    def Stop(self): self.Voice.stop()
    @property
    def Line(self): return self.Voice.line
'''
CHOP = '''
def onCook(scriptOp):
    scriptOp.clear()
    scriptOp.isTimeSlice = True
    scriptOp.rate = {rate}
    sound = parent().Voice.take(scriptOp.numSamples)
    scriptOp.copyNumpyArray(sound.reshape(1, -1), baseName="voice")
'''


def build(where):
    """Makes the component: Say and Stop, a CHOP with the voice, and the speakers."""
    old = where.op("kanti")
    if old:
        old.destroy()
    comp = where.create("baseCOMP", "kanti")
    code = comp.create("textDAT", "KantiExt")
    code.text = EXTENSION.format(path=os.path.abspath(__file__))
    names = ("ext0object", "ext0promote") if hasattr(comp.par, "ext0object") else ("extension1", "promoteextension1")
    setattr(comp.par, names[0], "op('./KantiExt').module.KantiExt(me)")
    setattr(comp.par, names[1], True)
    comp.par.opshortcut = "Kanti"
    comp.par.reinitextensions.pulse()
    calls = comp.create("textDAT", "callbacks")
    calls.text = CHOP.format(rate=RATE)
    voice = comp.create("scriptCHOP", "voice")
    voice.par.callbacks = calls
    out = comp.create("outCHOP", "out1")
    out.inputConnectors[0].connect(voice)
    speakers = comp.create("audiodeviceoutCHOP", "speakers")
    speakers.inputConnectors[0].connect(voice)
    return comp


if __name__ != "kanti_td":  # Run from the Textport, not loaded by the component.
    import td

    build(td.op("/project1") or td.root)
    td.op.Kanti.Say("Kanti is ready.")
