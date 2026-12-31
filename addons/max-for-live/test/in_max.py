"""in_max.py PATCH WAV [device]: a patch that opens in Max, says three sentences through kanti.say and records them.

With "device" it hosts the Max for Live device instead and plays one note on it."""
import json
import sys

wav = sys.argv[2].replace("\\", "/")
boxes = {
    "load": "loadbang", "wait": "delay 6000", "go": "t b b b",
    "dsp": ("message", "; dsp start"), "open": ("message", f"open {wav}"), "rec": ("message", "1"),
    "later": "delay 1500", "say": ("message", 'say "Ask Dr. Lee. The answer is 42. Goodbye."'),
    "voice": "kanti.say", "file": "sfrecord~ 1", "dac": "dac~", "end": "delay 1000", "off": ("message", "0"), "print": "print kanti",
}
lines = ["load:0 > wait:0", "wait:0 > go:0", "go:2 > open:0", "go:2 > dsp:0", "go:1 > rec:0", "go:0 > later:0", "later:0 > say:0", "say:0 > voice:0",
         "voice:0 > file:0", "voice:0 > dac:0", "voice:0 > dac:1", "voice:1 > print:0", "voice:2 > end:0", "end:0 > off:0",
         "open:0 > file:0", "rec:0 > file:0", "off:0 > file:0"]
out = {"go": 3, "voice": 3}
if sys.argv[3:]:
    boxes |= {"say": ("message", "midievent 144 60 100"), "voice": "amxd~ kanti-voice.amxd", "end": "delay 4000"}
    lines = [x for x in lines if not x.startswith("voice:")] + ["voice:0 > file:0", "voice:0 > dac:0", "voice:0 > dac:1", "later:0 > end:0"]
patch = {"fileversion": 1, "appversion": {"major": 9, "minor": 0, "revision": 0, "architecture": "x64", "modernui": 1},
         "classnamespace": "box", "rect": [60, 80, 500, 560], "boxes": [], "lines": []}
for n, (name, text) in enumerate(boxes.items()):
    kind, text = text if isinstance(text, tuple) else ("newobj", text)
    patch["boxes"].append({"box": {"id": name, "maxclass": kind, "text": text, "numoutlets": out.get(name, 1), "patching_rect": [30, 20 + 34 * n, 300, 22]}})
for line in lines:
    a, b = (s.split(":") for s in line.split(" > "))
    patch["lines"].append({"patchline": {"source": [a[0], int(a[1])], "destination": [b[0], int(b[1])]}})
json.dump({"patcher": patch}, open(sys.argv[1], "w"))
