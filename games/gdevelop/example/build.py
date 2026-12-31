"""Makes captain.json, a whole GDevelop game with a talking captain. Run it in the games folder."""
import json
from pathlib import Path

LINES = ["Welcome aboard. The ferry leaves at six.", "The lighthouse is straight ahead.", "Mind the third step, it is loose."]

def do(kind, *parameters, inverted=False):
    return {"type": {"value": kind, **({"inverted": True} if inverted else {})}, "parameters": list(parameters)}

def event(conditions, actions, events=()):
    return {"type": "BuiltinCommonInstructions::Standard", "conditions": conditions, "actions": actions, "events": list(events)}

def fill(color): return do("PrimitiveDrawing::FillColor", "Captain", '"%s"' % color)
def disc(x, y, r): return do("PrimitiveDrawing::Circle", "Captain", str(x), str(y), str(r))
def box(x1, y1, x2, y2): return do("PrimitiveDrawing::Rectangle", "Captain", str(x1), str(y1), str(x2), str(y2))

line = 'VariableString(Line[Variable(Next)])'
draw = event([], [
    fill("255;189;102"), disc(480, 280, 150),
    fill("36;33;54"), disc(428, 252, 13), disc(532, 252, 13),
    box(440, "335 - 3 - 30 * KantiTiny::Loudness()", 520, "335 + 3 + 30 * KantiTiny::Loudness()"),
    fill("245;239;226"), box(375, 115, 585, 175),
    fill("36;33;54"), box(350, 171, 610, 189)])
click = event([do("MouseButtonReleased", "", "Left")], [
    do("KantiTiny::Speak", "", line, "0", ""),
    do("TextObject::String", "Subtitle", "=", line),
    do("SetNumberVariable", "Next", "=", "mod(Variable(Next) + 1, 3)")])

def instance(name, x, y, z, w=0):
    return {"name": name, "x": x, "y": y, "zOrder": z, "layer": "", "angle": 0, "customSize": bool(w), "width": w, "height": 60 if w else 0,
            "locked": False, "numberProperties": [], "stringProperties": [], "initialVariables": []}

scene = {
    "name": "Harbour", "mangledName": "Harbour", "r": 23, "v": 42, "b": 58, "title": "Kanti Tiny", "standardSortMethod": True,
    "stopSoundsOnStartup": True, "disableInputWhenNotFocused": True, "objectsGroups": [], "behaviorsSharedData": [],
    "variables": [{"name": "Next", "type": "number", "value": 0},
                  {"name": "Line", "type": "array", "children": [{"type": "string", "value": s} for s in LINES]}],
    "objects": [
        {"name": "Captain", "type": "PrimitiveDrawing::Drawer", "variables": [], "effects": [], "behaviors": [], "fillOpacity": 255, "outlineSize": 0,
         "outlineOpacity": 0, "absoluteCoordinates": True, "clearBetweenFrames": True, "antialiasing": "medium",
         "fillColor": {"r": 255, "g": 189, "b": 102}, "outlineColor": {"r": 0, "g": 0, "b": 0}},
        {"name": "Subtitle", "type": "TextObject::Text", "variables": [], "effects": [], "behaviors": [],
         "content": {"bold": False, "italic": False, "underlined": False, "smoothed": True, "font": "", "textAlignment": "center", "verticalTextAlignment": "top",
                     "characterSize": 30, "lineHeight": 0, "color": "245;239;226", "text": "Click to talk to the captain", "isOutlineEnabled": False,
                     "outlineColor": "255;255;255", "outlineThickness": 2, "isShadowEnabled": False, "shadowColor": "0;0;0", "shadowOpacity": 127,
                     "shadowAngle": 90, "shadowDistance": 4, "shadowBlurRadius": 2}}],
    "instances": [instance("Captain", 0, 0, 1), instance("Subtitle", 0, 490, 2, 960)],
    "events": [draw, click],
    "layers": [{"name": "", "visibility": True, "effects": [], "cameras": [], "renderingType": "2d", "isLightingLayer": False, "followBaseLayerCamera": False,
                "ambientLightColorR": 200, "ambientLightColorG": 200, "ambientLightColorB": 200, "camera3DFarPlaneDistance": 10000,
                "camera3DNearPlaneDistance": 3, "camera3DFieldOfView": 45}],
}
game = {
    "firstLayout": "Harbour", "gdVersion": {"build": 99, "major": 5, "minor": 5, "revision": 0},
    "properties": {"name": "Kanti Tiny: a talking captain", "description": "Click, and the captain says his next line. Offline.", "author": "Kanti AI",
                   "version": "1.0.1", "packageName": "com.kantiai.captain", "windowWidth": 960, "windowHeight": 600, "maxFPS": 60, "minFPS": 20,
                   "scaleMode": "linear", "sizeOnStartupMode": "", "orientation": "landscape", "projectFile": "captain.json", "folderProject": False,
                   "useExternalSourceFiles": False, "verticalSync": False, "antialiasingMode": "MSAA", "adaptGameResolutionAtRuntime": True,
                   "platformSpecificAssets": {}, "loadingScreen": {"showGDevelopSplash": True}, "watermark": {"showWatermark": True, "placement": "bottom-left"},
                   "authorIds": [], "categories": [], "playableDevices": ["keyboard", "mobile"], "extensionProperties": [],
                   "platforms": [{"name": "GDevelop JS platform"}], "currentPlatform": "GDevelop JS platform"},
    "resources": {"resources": [], "resourceFolders": []}, "objects": [], "objectsGroups": [], "variables": [],
    "layouts": [scene], "externalEvents": [], "externalLayouts": [], "externalSourceFiles": [],
    "eventsFunctionsExtensions": [json.loads(Path("gdevelop/KantiTiny.json").read_text())],
}
Path("gdevelop/example/captain.json").write_text(json.dumps(game, indent=1, ensure_ascii=False) + "\n")
