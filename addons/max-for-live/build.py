"""build.py KANTI.WASM FOLDER: write the Max package and the Max for Live device.

The voice is inside the script, so the device is one file and needs no other."""
import base64
import json
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
wasm, out = sys.argv[1:]
code = open(os.path.join(HERE, "src/kanti.say.js")).read().replace("@WASM@", base64.b64encode(open(wasm, "rb").read()).decode())


def patch(boxes, lines, rect, **more):
    body = {"fileversion": 1, "appversion": {"major": 9, "minor": 0, "revision": 0, "architecture": "x64", "modernui": 1},
            "classnamespace": "box", "rect": rect, "boxes": [], "lines": [], **more}
    for name, box in boxes.items():
        box.setdefault("maxclass", "newobj")
        body["boxes"].append({"box": {"id": name, **box}})
    for line in lines:
        a, b = line.split(" > ")
        (a, i), (b, j) = (s.split(":") for s in (a, b))
        body["lines"].append({"patchline": {"source": [a, int(i)], "destination": [b, int(j)]}})
    return {"patcher": body}


def save(name, data):
    path = os.path.join(out, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(data if isinstance(data, str) else json.dumps(data, indent=1))


def engine(x, y, tag, script):
    return {
        "load": {"text": f"loadmess use {tag}a {tag}b", "patching_rect": [x, y, 170, 22]},
        "js": {**script, "numinlets": 2, "numoutlets": 4, "outlettype": ["", "", "", ""]},
        "a": {"text": f"buffer~ {tag}a 60000", "patching_rect": [x + 330, y + 130, 160, 22]},
        "b": {"text": f"buffer~ {tag}b 60000", "patching_rect": [x + 330, y + 160, 160, 22]},
        "line": {"text": "line~", "numinlets": 2, "numoutlets": 2, "outlettype": ["signal", "bang"], "patching_rect": [x + 130, y + 130, 50, 22]},
        "play": {"text": f"play~ {tag}a", "numinlets": 1, "numoutlets": 1, "outlettype": ["signal"], "patching_rect": [x, y + 170, 110, 22]},
    }


WAY = ["js:0 > play:0", "js:1 > line:0", "line:0 > play:0", "line:1 > js:1"]
save("javascript/kanti.say.js", code)
save("patchers/kanti.say.maxpat", patch({
    "in": {"maxclass": "inlet", "comment": "say TEXT, stop", "patching_rect": [250, 20, 30, 30]},
    **engine(40, 40, "#0_kanti_", {"text": "v8 kanti.say.js", "patching_rect": [40, 100, 130, 22]}),
    "sound": {"maxclass": "outlet", "comment": "signal", "patching_rect": [40, 250, 30, 30]},
    "now": {"maxclass": "outlet", "comment": "the sentence that starts", "patching_rect": [100, 250, 30, 30]},
    "end": {"maxclass": "outlet", "comment": "bang at the end", "patching_rect": [160, 250, 30, 30]},
}, ["in:0 > js:0", "load:0 > js:0", *WAY, "play:0 > sound:0", "js:2 > now:0", "js:3 > end:0"], [80, 80, 620, 300]))

note = {"maxclass": "comment", "linecount": 1}
save("help/kanti.say.maxhelp", patch({
    "title": {**note, "text": "kanti.say", "fontsize": 26, "fontface": 1, "patching_rect": [30, 20, 300, 36]},
    "what": {**note, "text": "Send it words, get a voice as a signal. It works without the internet.", "fontsize": 14, "patching_rect": [30, 58, 560, 24]},
    "m1": {"maxclass": "message", "text": "say \"Drop the bass in four bars.\"", "patching_rect": [30, 110, 210, 22]},
    "m2": {"maxclass": "message", "text": "say \"Doors open at 7:30 PM. Tickets are 10. Bring a friend, or two.\"", "patching_rect": [60, 142, 370, 22]},
    "m3": {"maxclass": "message", "text": "stop", "patching_rect": [90, 174, 40, 22]},
    "n3": {**note, "text": "Quotes keep commas and numbers as you typed them.", "patching_rect": [440, 142, 290, 20]},
    "own": {"maxclass": "textedit", "text": "Type your own line here", "keymode": 1, "outputmode": 1, "nosymquotes": 1, "patching_rect": [260, 174, 260, 40]},
    "n4": {**note, "text": "Press Enter to hear it", "patching_rect": [530, 184, 150, 20]},
    "say": {"text": "kanti.say", "numinlets": 1, "numoutlets": 3, "outlettype": ["signal", "", ""], "patching_rect": [30, 240, 110, 22]},
    "gain": {"text": "*~ 0.7", "numinlets": 2, "numoutlets": 1, "outlettype": ["signal"], "patching_rect": [30, 290, 50, 22]},
    "dac": {"maxclass": "ezdac~", "numinlets": 2, "patching_rect": [30, 340, 50, 50]},
    "n1": {**note, "text": "Click to switch the sound on", "patching_rect": [90, 355, 220, 20]},
    "now": {"maxclass": "message", "text": "", "patching_rect": [160, 290, 380, 22]},
    "n2": {**note, "text": "The sentence that starts now. The right outlet bangs at the end.", "patching_rect": [160, 316, 420, 20]},
    "end": {"maxclass": "button", "patching_rect": [130, 270, 18, 18]},
}, ["m1:0 > say:0", "m2:0 > say:0", "m3:0 > say:0", "own:0 > say:0", "say:0 > gain:0", "gain:0 > dac:0", "gain:0 > dac:1",
    "say:1 > now:1", "say:2 > end:0"], [80, 80, 720, 440]))

# The device: type a line, press Say or play any note.
param = lambda name, kind: {"parameter_enable": 1, "saved_attribute_attributes": {"valueof": {
    "parameter_longname": name, "parameter_shortname": name, "parameter_type": kind, "parameter_invisible": 1}}}
button = lambda x, y, name: {"maxclass": "live.text", "mode": 0, "text": name, "texton": name, "numinlets": 1, "numoutlets": 2,
                             "outlettype": ["", ""], "presentation": 1, "presentation_rect": [x, 118, 76, 24],
                             "patching_rect": [x + 330, y, 76, 24], "parameter_enable": 0}
device = patch({
    "name": {**note, "text": "Kanti Voice", "fontsize": 14, "fontface": 1, "presentation": 1, "presentation_rect": [8, 6, 120, 22], "patching_rect": [30, 10, 120, 22]},
    "tip": {**note, "text": "Play any note to hear the line", "fontsize": 10, "presentation": 1, "presentation_rect": [172, 121, 170, 18], "patching_rect": [160, 10, 200, 20]},
    "own": {"maxclass": "textedit", "text": "Drop the bass in four bars.", "keymode": 1, "outputmode": 1, "nosymquotes": 1, "fontsize": 14, "numinlets": 1, "numoutlets": 4,
            "outlettype": ["", "int", "", ""], "presentation": 1, "presentation_rect": [8, 32, 330, 78], "patching_rect": [30, 130, 300, 60], **param("Line", 3)},
    "note": {"text": "notein", "numinlets": 1, "numoutlets": 3, "outlettype": ["int", "int", "int"], "patching_rect": [30, 40, 50, 22]},
    "strip": {"text": "stripnote", "numinlets": 2, "numoutlets": 2, "outlettype": ["", ""], "patching_rect": [30, 70, 60, 22]},
    "hit": {"text": "t b", "numinlets": 1, "numoutlets": 1, "outlettype": ["bang"], "patching_rect": [30, 100, 30, 22]},
    "go": button(8, 40, "Say"), "halt": button(90, 70, "Stop"),
    "stop": {"maxclass": "message", "text": "stop", "patching_rect": [420, 100, 40, 22]},
    **engine(30, 220, "---kanti_", {"maxclass": "v8.codebox", "code": code, "filename": "none", "patching_rect": [30, 250, 300, 80]}),
    "out": {"text": "plugout~", "numinlets": 2, "numoutlets": 2, "outlettype": ["signal", "signal"], "patching_rect": [30, 400, 60, 22]},
}, ["note:0 > strip:0", "note:1 > strip:1", "strip:0 > hit:0", "hit:0 > own:0", "go:0 > own:0", "halt:0 > stop:0", "stop:0 > js:0", "own:0 > js:0",
    "load:0 > js:0", *WAY, "play:0 > out:0", "play:0 > out:1"], [80, 80, 720, 480],
    openinpresentation=1, devicewidth=348.0)
body = json.dumps(device).encode() + b"\n\0"
path = os.path.join(out, "devices/Kanti Voice.amxd")
os.makedirs(os.path.dirname(path), exist_ok=True)
with open(path, "wb") as f:  # "iiii" is an instrument.
    f.write(b"ampf" + struct.pack("<I", 4) + b"iiii" + b"meta" + struct.pack("<II", 4, 0) + b"ptch" + struct.pack("<I", len(body)) + body)
