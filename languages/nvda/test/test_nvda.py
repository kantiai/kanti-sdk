#!/usr/bin/env python3
"""Test NVDA kanti_tiny SynthDriver against a lightweight NVDA harness and all 50 sentences."""
import os
import sys
import threading
import types
from pathlib import Path


def fnv1a(data: bytes) -> int:
    s = 2166136261
    for b in data:
        s = ((s ^ b) * 16777619) & 0xFFFFFFFF
    return s


def install_nvda_stubs():
    """Register minimal NVDA module interfaces (nvwave, speech.commands, synthDriverHandler)."""
    class Signal:
        def __init__(self):
            self.handlers = []

        def register(self, fn):
            self.handlers.append(fn)

        def notify(self, **kwargs):
            for fn in list(self.handlers):
                fn(**kwargs)

    class WavePlayer:
        last_instance = None

        def __init__(self, channels, samplesPerSec, bitsPerSample, outputDevice=None):
            assert channels == 1 and samplesPerSec == 24000 and bitsPerSample == 16
            self.buf = bytearray()
            self.stopped = False
            self.closed = False
            WavePlayer.last_instance = self

        def feed(self, data: bytes):
            self.buf.extend(data)

        def stop(self):
            self.stopped = True

        def pause(self, switch):
            pass

        def idle(self):
            pass

        def close(self):
            self.closed = True

    class IndexCommand:
        def __init__(self, index):
            self.index = index

    class CharacterModeCommand:
        def __init__(self, state):
            self.state = state

    class BreakCommand:
        def __init__(self, time=0):
            self.time = time

    class BaseSynthDriver:
        def __init__(self):
            pass

    nvwave_mod = types.ModuleType("nvwave")
    nvwave_mod.WavePlayer = WavePlayer

    speech_mod = types.ModuleType("speech")
    speech_cmd_mod = types.ModuleType("speech.commands")
    speech_cmd_mod.IndexCommand = IndexCommand
    speech_cmd_mod.CharacterModeCommand = CharacterModeCommand
    speech_cmd_mod.BreakCommand = BreakCommand
    speech_mod.commands = speech_cmd_mod

    sdh_mod = types.ModuleType("synthDriverHandler")
    sdh_mod.SynthDriver = BaseSynthDriver
    sdh_mod.synthIndexReached = Signal()
    sdh_mod.synthDoneSpeaking = Signal()

    sys.modules["nvwave"] = nvwave_mod
    sys.modules["speech"] = speech_mod
    sys.modules["speech.commands"] = speech_cmd_mod
    sys.modules["synthDriverHandler"] = sdh_mod
    return WavePlayer, IndexCommand, sdh_mod.synthIndexReached, sdh_mod.synthDoneSpeaking


def main():
    lib_path = sys.argv[1]
    sent_path = sys.argv[2]
    exp_path = sys.argv[3]
    os.environ["KANTI_LIB"] = lib_path

    WavePlayer, IndexCommand, idx_sig, done_sig = install_nvda_stubs()

    addon_dir = Path(__file__).resolve().parent.parent / "addon" / "synthDrivers"
    sys.path.insert(0, str(addon_dir))
    import kanti_tiny

    assert kanti_tiny.SynthDriver.check()
    driver = kanti_tiny.SynthDriver()
    player = WavePlayer.last_instance

    reached = []
    done_ev = threading.Event()
    idx_sig.register(lambda synth, index: reached.append(index))
    done_sig.register(lambda synth: done_ev.set())

    with open(sent_path, "r", encoding="utf-8") as fs, open(exp_path, "r", encoding="utf-8") as fe:
        sentences = [l.rstrip("\r\n") for l in fs]
        expected = [tuple(map(int, l.split())) for l in fe]
    assert len(sentences) == 50 and len(expected) == 50

    try:
        for text, (idx, exp_n, exp_h) in zip(sentences, expected):
            player.buf.clear()
            reached.clear()
            done_ev.clear()
            driver.speak([text, IndexCommand(idx)])
            assert done_ev.wait(timeout=15.0), f"timeout on line {idx}"
            assert reached == [idx], f"index not reached on line {idx}"
            pcm = bytes(player.buf)
            assert len(pcm) == exp_n * 2 and fnv1a(pcm) == exp_h, (
                f"nvda mismatch line {idx}: got ({len(pcm)//2}, {fnv1a(pcm)}) expected ({exp_n}, {exp_h})"
            )

        # Cancel test
        driver.cancel()
        assert player.stopped
        print("kanti-nvda: 50 of 50 sentences match sample for sample (SynthDriver + IndexCommand + cancel)")
    finally:
        driver.terminate()
        assert player.closed


if __name__ == "__main__":
    main()
