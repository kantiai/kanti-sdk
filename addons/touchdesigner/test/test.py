"""The voice of the component, outside TouchDesigner: 50 sentences, sample for sample, then the sound the way TouchDesigner asks for it."""
import importlib.util
import pathlib
import time

import numpy as np

top = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("kanti_td", top / "kanti_td.py")
td = importlib.util.module_from_spec(spec)
spec.loader.exec_module(td)
voice = td.Voice()
read = lambda n: (top / "test" / n).read_text(encoding="utf-8").split("\n")
for i, (text, want) in enumerate(zip(filter(None, read("sentences.txt")), read("expected.txt")), 1):
    pcm, h = voice.pcm(text), 2166136261
    for b in pcm.astype("<i2").tobytes():
        h = (h ^ b) * 16777619 & 0xFFFFFFFF
    assert f"{i} {len(pcm)} {h}" == want.strip()
assert i == 50
assert td.sentences("Ask Dr. Lee.  It is 7:30 PM. Go!") == ["Ask Dr. Lee.", "It is 7:30 PM.", "Go!"]

voice.say("Doors open in five minutes. Please find your seat.")
heard, lines, slowest = [], [], 0
for _ in range(60 * 6):  # six seconds at 60 frames, 400 samples a frame
    t = time.perf_counter()
    heard.append(voice.take(400))
    slowest = max(slowest, time.perf_counter() - t)
    if voice.line and voice.line not in lines:
        lines.append(voice.line)
    time.sleep(1 / 60)
assert lines == ["Doors open in five minutes.", "Please find your seat."], lines
want = np.concatenate([voice.pcm(s) for s in lines]).astype(np.float32) / 32768
all_ = np.concatenate(heard)
start = int(np.flatnonzero(all_)[0]) - int(np.flatnonzero(want)[0])
print(f"first sound after {start / 24000 * 1000:.0f} ms, slowest frame {slowest * 1000:.2f} ms")
voice.say("This one is stopped.")
time.sleep(0.5)
voice.stop()
assert not voice.take(400).any() and voice.line == ""
print("PASS touchdesigner: 50 of 50 sentences match, sample for sample")
