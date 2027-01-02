"""build.py: makes dist/Kanti-Tiny.alfredworkflow. An Alfred workflow is a zip with info.plist in it."""
import os
import plistlib
import zipfile

os.chdir(os.path.dirname(os.path.abspath(__file__)))
README = """## Usage

Type `kanti` and a sentence to hear it. Run `kanti` without a text, or `kantistop`, to stop.

`kantiwav` and a sentence saves it as a WAV file on your Desktop.

Select text in any app and use the [Universal Action](https://www.alfredapp.com/help/features/universal-actions/) **Read Aloud with Kanti**. For one key press, set the Hotkey in the workflow.

English only. The voice is in the workflow: 254 KB, no account, no network request when it speaks.

[Hear the voice](https://kantiai.com/?utm_source=alfred&utm_medium=listing)
"""


def keyword(uid, var, title, sub, need):
    return {"type": "alfred.workflow.input.keyword", "uid": uid, "version": 1, "config": {
        "argumenttype": need, "keyword": "{var:%s}" % var, "text": title, "subtext": sub, "withspace": need != 2}}


def script(uid, what):
    return {"type": "alfred.workflow.action.script", "uid": uid, "version": 2, "config": {
        "concurrently": True, "escaping": 102, "script": './kanti.sh %s "$1"' % what, "scriptargtype": 1, "scriptfile": "", "type": 11}}


def setting(var, label, value):
    return {"type": "textfield", "variable": var, "label": label, "description": "", "config": {"default": value, "placeholder": value, "required": True, "trim": True}}


objects = [
    keyword("K1", "say_keyword", "Read aloud: {query}", "Kanti Tiny speaks on your Mac. Without a text: stop", 1),
    keyword("K2", "stop_keyword", "Stop reading", "Kanti Tiny", 2),
    keyword("K3", "wav_keyword", "Save as a WAV file: {query}", "On your Desktop, 24 kHz", 0),
    {"type": "alfred.workflow.trigger.universalaction", "uid": "U1", "version": 1, "config": {"acceptsmulti": 0, "name": "Read Aloud with Kanti", "text": True}},
    {"type": "alfred.workflow.trigger.hotkey", "uid": "H1", "version": 2, "config": {"action": 0, "argument": 1, "focusedappvariable": False, "focusedappvariablename": "", "hotkey": 0, "hotmod": 0, "leftcursor": False, "modsmode": 0, "relatedAppsMode": 0}},
    script("S1", "play"), script("S2", "stop"), script("S3", "save"),
    {"type": "alfred.workflow.output.notification", "uid": "N1", "version": 1, "config": {"title": "Saved", "text": "{query}", "lastpathcomponent": True, "onlyshowifquerypopulated": True, "removeextension": False}},
]
wires = {"K1": "S1", "K2": "S2", "K3": "S3", "U1": "S1", "H1": "S1", "S3": "N1"}
places = {"K1": (30, 30), "U1": (30, 160), "H1": (30, 290), "S1": (280, 160), "K2": (30, 420), "S2": (280, 420), "K3": (30, 550), "S3": (280, 550), "N1": (510, 550)}
plist = {
    "bundleid": "com.kantiai.alfred", "category": "Tools", "createdby": "Kanti AI", "description": "Read any text aloud with a small offline voice",
    "disabled": False, "name": "Kanti Tiny", "readme": README, "version": "1.1.0", "webaddress": "https://kantiai.com/?utm_source=alfred&utm_medium=listing",
    "objects": objects, "connections": {a: [{"destinationuid": b, "modifiers": 0, "modifiersubtext": "", "vitoclose": False}] for a, b in wires.items()},
    "uidata": {k: {"xpos": x, "ypos": y} for k, (x, y) in places.items()}, "variables": {}, "variablesdontexport": [],
    "userconfigurationconfig": [setting("say_keyword", "Keyword: read aloud", "kanti"), setting("stop_keyword", "Keyword: stop", "kantistop"), setting("wav_keyword", "Keyword: save as WAV", "kantiwav")],
}
os.makedirs("dist", exist_ok=True)
with zipfile.ZipFile("dist/Kanti-Tiny.alfredworkflow", "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("info.plist", plistlib.dumps(plist))
    for f in ("say.js", "kanti.sh", "kanti.wasm", "kanti-simd.wasm", "icon.png", "LICENSE", "NOTICE", "CMUDICT-LICENSE"):
        z.write(f)
print("dist/Kanti-Tiny.alfredworkflow", os.path.getsize("dist/Kanti-Tiny.alfredworkflow"), "bytes")
