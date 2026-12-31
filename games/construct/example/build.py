"""Makes captain.c3p, a whole Construct 3 project with a talking captain. Needs Pillow. Run it in the games folder."""
import io, itertools, json
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo
from PIL import Image, ImageDraw

LINES = ["Welcome aboard. The ferry leaves at six.", "The lighthouse is straight ahead.", "Mind the third step, it is loose."]
SKIN, INK, PAPER, SEA = (255, 189, 102), (36, 33, 54), (245, 239, 226), (23, 42, 58)
sid = itertools.count(100000000000001).__next__

def png(image):
    out = io.BytesIO()
    image.save(out, "PNG")
    return out.getvalue()

def captain():
    big = Image.new("RGBA", (1200, 1260))
    d = ImageDraw.Draw(big)
    d.ellipse((0, 60, 1200, 1260), fill=SKIN)
    for x in (392, 808): d.ellipse((x - 52, 500, x + 52, 604), fill=INK)
    d.rectangle((180, 0, 1020, 240), fill=PAPER)
    d.rectangle((80, 224, 1120, 296), fill=INK)
    return big.resize((300, 315), Image.LANCZOS)

def sprite(name, w, h, number):
    return {"name": name, "plugin-id": "Sprite", "sid": sid(), "isGlobal": False, "editorNewInstanceIsReplica": True, "instanceVariables": [], "behaviorTypes": [],
            "effectTypes": [], "animations": {"items": [{"frames": [{"width": w, "height": h, "originX": .5, "originY": .5, "originalSource": "", "exportFormat": "lossless",
            "exportQuality": .8, "fileType": "image/png", "imageSpriteId": number, "useCollisionPoly": True, "duration": 1, "tag": ""}], "sid": sid(), "name": "Face",
            "isLooping": False, "isPingPong": False, "repeatCount": 1, "repeatTo": 0, "speed": 0}], "subfolders": []}}

def single(name, uid):
    return {"name": name, "plugin-id": name, "sid": sid(), "singleglobal-inst": {"type": name, "properties": {}, "uid": uid, "sid": sid(), "tags": ""}}

def instance(kind, uid, x, y, w, h, origin, properties):
    return {"type": kind, "properties": properties, "uid": uid, "sid": sid(), "tags": "", "instanceVariables": {}, "behaviors": {}, "materialSurfaceType": "smooth",
            "showing": True, "locked": False, "world": {"x": x, "y": y, "width": w, "height": h, "originX": origin, "originY": origin, "color": [1, 1, 1, 1], "z": 0, "angle": 0}}

def ace(who, what, **parameters):
    return {"id": what, "objectClass": who, "sid": sid(), "parameters": parameters}

face = {"initially-visible": True, "initial-animation": "Face", "initial-frame": 0, "enable-collisions": False, "live-preview": False}
words = {"text": "Click to talk to the captain", "enable-bbcode": False, "font": "Arial", "size": 22, "line-height": 0, "bold": False, "italic": False,
         "color": [c / 255 for c in PAPER] + [1], "horizontal-alignment": "center", "vertical-alignment": "top", "wrapping": "word", "text-direction": "ltr",
         "icon-set": -1, "initially-visible": True, "origin": "top-left", "read-aloud": False}
sea = [c / 255 for c in SEA] + [1]
layer = {"name": "Layer 0", "overriden": 0, "subLayers": [], "instances": [
            instance("Captain", 2, 480, 272, 300, 315, .5, face), instance("Mouth", 3, 480, 335, 80, 6, .5, face), instance("Subtitle", 4, 0, 490, 960, 60, 0, words)],
         "sid": sid(), "effectTypes": [], "isInitiallyVisible": True, "isInitiallyInteractive": True, "isHTMLElementsLayer": False, "color": [1, 1, 1, 1],
         "backgroundColor": sea, "isTransparent": False, "sampling": "auto", "parallaxX": 1, "parallaxY": 1, "scaleRate": 1, "forceOwnTexture": False,
         "renderingMode": "3d", "drawOrder": "z-order", "useRenderCells": False, "blendMode": "normal", "zElevation": 0, "global": False}
layout = {"name": "Harbour", "layers": [layer], "sid": sid(), "nonworld-instances": [], "effectTypes": [], "width": 960, "height": 600, "unboundedScrolling": False,
          "sampling": "auto", "vpX": .5, "vpY": .5, "projection": "perspective", "eventSheet": "Harbour events"}

line = 'next = 0 ? "%s" : next = 1 ? "%s" : "%s"' % tuple(LINES)
events = [
    {"eventType": "variable", "name": "next", "type": "number", "initialValue": "0", "comment": "", "isStatic": False, "isConstant": False, "sid": sid()},
    {"eventType": "block", "conditions": [ace("Mouse", "on-click", **{"mouse-button": "left", "click-type": "clicked"})], "sid": sid(), "actions": [
        ace("KantiTiny", "speak", text=line, reading="0"), ace("Subtitle", "set-text", text=line), ace("System", "set-eventvar-value", variable="next", value="(next + 1) % 3")]},
    {"eventType": "block", "conditions": [ace("System", "every-tick")], "sid": sid(), "actions": [ace("Mouth", "set-height", height="6 + 60 * KantiTiny.Loudness")]}]

def folder(*items): return {"items": list(items), "subfolders": []}
def plugin(name, author="Scirra", **more): return {"type": "plugin", "id": name, "name": more.pop("title", name), "author": author, "bundled": False, **more}

project = {
    "projectFormatVersion": 1, "savedWithRelease": 51502, "name": "Kanti Tiny: a talking captain", "runtime": "c3", "useWorker": "auto", "bundleAddons": False,
    "usedAddons": [plugin("KantiTiny", "Kanti AI", title="Kanti Tiny", version="1.0.1.0", sdkVersion=2), plugin("Mouse"), plugin("Sprite"), plugin("Text")],
    "uniqueId": "kanticaptain", "objectTypes": folder("KantiTiny", "Mouse", "Captain", "Mouth", "Subtitle"), "functionsName": "Functions", "autosaveData": None,
    "containers": [], "families": folder(), "layouts": folder("Harbour"), "eventSheets": folder("Harbour events"),
    "rootFileFolders": {k: folder() for k in ["script", "sound", "music", "video", "font", "icon", "general"]},
    "timelines": {"items": [], "subfolders": [folder()]}, "flowcharts": folder(), "models3d": folder(),
    "properties": {"description": "Click, and the captain says his next line. Offline.", "version": "1.0.1.0", "autoIncrementVersion": False, "author": "Kanti AI",
        "authorEmail": "", "authorWebsite": "https://kantiai.com", "appId": "", "androidAppCategory": "game", "pixelRounding": False, "fov": 0.7853981633974483,
        "useLoaderLayout": False, "fullscreenMode": "letterbox-scale", "fullscreenQuality": "high", "viewportFit": "auto", "backgroundColor": sea, "splashColor": [1, 1, 1, 0],
        "useThemeColor": False, "themeColor": [1, 1, 1, 0], "orientations": "landscape", "webgpu": "auto", "multitexturing": "auto", "gpuPreference": "high-performance",
        "framerateMode": "vsync", "fixedFramerate": 30, "sampling": "trilinear", "downscaling": "medium", "renderingMode": "auto", "anisotropicFiltering": "auto",
        "zNear": 10, "zFar": 100000, "maxSpriteSheetSize": 2048, "loaderStyle": "splash", "preloadSounds": True, "uidAllocationMode": "increment", "collisionsMode": "3d",
        "zAxisScale": "regular", "cordovaiOSScheme": "app", "cordovaAndroidScheme": "https", "exportFileStructure": "folders", "scriptsType": "module"},
    "viewportWidth": 960, "viewportHeight": 600, "firstLayout": "Harbour"}

text = {"name": "Subtitle", "plugin-id": "Text", "sid": sid(), "isGlobal": False, "editorNewInstanceIsReplica": True, "instanceVariables": [], "behaviorTypes": [], "effectTypes": []}
files = {
    "project.c3proj": project, "layouts/Harbour.json": layout, "eventSheets/Harbour events.json": {"name": "Harbour events", "events": events, "sid": sid()},
    "objectTypes/KantiTiny.json": single("KantiTiny", 0), "objectTypes/Mouse.json": single("Mouse", 1), "objectTypes/Subtitle.json": text,
    "objectTypes/Captain.json": sprite("Captain", 300, 315, 1), "objectTypes/Mouth.json": sprite("Mouth", 80, 60, 2),
    "images/captain-face-000.png": png(captain()), "images/mouth-face-000.png": png(Image.new("RGBA", (80, 60), INK))}
with ZipFile("construct/example/captain.c3p", "w", ZIP_DEFLATED) as z:
    for name, data in files.items():
        z.writestr(ZipInfo(name, (2026, 12, 31, 0, 0, 0)), data if isinstance(data, bytes) else json.dumps(data, indent="\t"), compress_type=ZIP_DEFLATED)
