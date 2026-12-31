"""Runs the plugin in RPG Maker's own open source game core (MV, MIT licence) in Chromium: three messages on a map.
MZ has the same message window and plugin manager on top of this core. MZ itself is not free and is not used here.
Usage, in the games folder: python3 rpgmaker/test/engine.py CORESCRIPT_FOLDER [FOLDER FOR PICTURES]
CORESCRIPT_FOLDER is a copy of https://github.com/rpgtkoolmv/corescript"""
import functools, http.server, io, json, sys, tempfile, threading
from pathlib import Path
from PIL import Image, ImageDraw
from playwright.sync_api import sync_playwright

core, pictures = Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None
SAY = ["Welcome aboard, \\N[1].\nThe ferry leaves at \\C[2]six\\C[0].\\!", "...", "\\{Mind the third step.\\}\\. It is loose."]
HEARD = ["Welcome aboard, Harold. The ferry leaves at six.", "Mind the third step. It is loose."]

def command(code, *parameters): return {"code": code, "indent": 0, "parameters": list(parameters)}

talk = []
for message in SAY:
    talk += [command(101, "", 0, 0, 2)] + [command(401, line) for line in message.split("\n")]
page = {"conditions": {k: False for k in ["actorValid", "itemValid", "selfSwitchValid", "switch1Valid", "switch2Valid", "variableValid"]}, "directionFix": False,
        "image": {"characterIndex": 0, "characterName": "", "direction": 2, "pattern": 0, "tileId": 0}, "list": talk + [command(123, "A", 0), command(0)],
        "moveFrequency": 3, "moveRoute": {"list": [command(0)], "repeat": True, "skippable": False, "wait": False}, "moveSpeed": 3, "moveType": 0,
        "priorityType": 0, "stepAnime": False, "through": False, "trigger": 3, "walkAnime": True}
done = {**page, "conditions": {**page["conditions"], "selfSwitchCh": "A", "selfSwitchValid": True}, "list": [command(0)], "trigger": 0}
still = {"name": "", "pan": 0, "pitch": 100, "volume": 0}
vehicle = {"bgm": still, "characterIndex": 0, "characterName": "", "startMapId": 0, "startX": 0, "startY": 0}
map_ = {"autoplayBgm": False, "autoplayBgs": False, "battleback1Name": "", "battleback2Name": "", "bgm": still, "bgs": still, "data": [0] * (17 * 13 * 6), "disableDashing": False,
        "displayName": "", "encounterList": [], "encounterStep": 30, "events": [None, {"id": 1, "name": "Captain", "note": "", "pages": [page, done], "x": 0, "y": 0}], "height": 13,
        "note": "", "parallaxLoopX": False, "parallaxLoopY": False, "parallaxName": "Harbour", "parallaxShow": True, "parallaxSx": 0, "parallaxSy": 0, "scrollType": 0,
        "specifyBattleback": False, "tilesetId": 1, "width": 17}
system = {"airship": vehicle, "boat": vehicle, "ship": vehicle, "armorTypes": [""], "attackMotions": [], "battleBgm": still, "battleback1Name": "", "battleback2Name": "", "battlerHue": 0,
          "battlerName": "", "currencyUnit": "G", "defeatMe": still, "editMapId": 1, "elements": [""], "equipTypes": ["", "Weapon"], "gameTitle": "Kanti Tiny", "gameoverMe": still,
          "locale": "en_US", "magicSkills": [], "menuCommands": [True] * 6, "optDisplayTp": False, "optDrawTitle": True, "optExtraExp": False, "optFloorDeath": False,
          "optFollowers": False, "optSideView": False, "optSlipDeath": False, "optTransparent": True, "partyMembers": [1], "skillTypes": [""], "sounds": [still] * 24, "startMapId": 1,
          "startX": 8, "startY": 6, "switches": ["", ""], "terms": {"basic": [""] * 10, "commands": [""] * 26, "params": [""] * 10, "messages": {}}, "testBattlers": [], "testTroopId": 1,
          "title1Name": "", "title2Name": "", "titleBgm": still, "variables": ["", "Mouth"], "versionId": 1, "victoryMe": still, "weaponTypes": [""], "windowTone": [0, 0, 0, 0]}
actor = {"id": 1, "battlerName": "", "characterIndex": 0, "characterName": "", "classId": 1, "equips": [0], "faceIndex": 0, "faceName": "", "traits": [], "initialLevel": 1, "maxLevel": 99,
         "name": "Harold", "nickname": "", "note": "", "profile": ""}
class_ = {"id": 1, "expParams": [30, 20, 30, 30], "traits": [], "learnings": [], "name": "Captain", "note": "", "params": [[100] * 100 for _ in range(8)]}
data = {"Actors": [None, actor], "Classes": [None, class_], "Tilesets": [None, {"id": 1, "flags": [16] * 8192, "mode": 1, "name": "", "note": "", "tilesetNames": [""] * 9}],
        "System": system, "MapInfos": [None, {"id": 1, "expanded": False, "name": "Harbour", "order": 1, "parentId": 0, "scrollX": 0, "scrollY": 0}], "Map001": map_,
        **{n: [None] for n in "Skills Items Weapons Armors Enemies Troops States Animations CommonEvents".split()}}
skin = Image.new("RGBA", (192, 192))
d = ImageDraw.Draw(skin)
d.rectangle((0, 0, 95, 95), fill=(23, 42, 58, 230))
d.rounded_rectangle((97, 1, 190, 94), 10, outline=(255, 189, 102, 255), width=4)
d.rectangle((96, 144, 191, 191), fill=(245, 239, 226, 255))
d.rectangle((96 + 2 * 12, 144, 96 + 3 * 12 - 1, 155), fill=(255, 189, 102, 255))

with tempfile.TemporaryDirectory() as folder, sync_playwright() as p:
    root = Path(folder)
    (root / "js/plugins").mkdir(parents=True); (root / "data").mkdir(); (root / "img/system").mkdir(parents=True)
    for name in "core managers objects scenes sprites windows".split():
        parts = json.loads((core / f"rpg_{name}.json").read_text())
        (root / f"js/rpg_{name}.js").write_text("\n".join((core / part).read_text(encoding="utf-8-sig") for part in parts))
    (root / "js/libs").symlink_to((core / "js/libs").resolve()); (root / "fonts").mkdir()
    (root / "js/plugins/KantiTiny.js").write_text(Path("rpgmaker/KantiTiny.js").read_text())
    settings = {"messages": "true", "speakers": "[]", "volume": "90", "mouth": "1"}
    (root / "js/plugins.js").write_text("var $plugins = " + json.dumps([{"name": "KantiTiny", "status": True, "description": "", "parameters": settings}]))
    # MV has no named commands, so note them down the way MZ does. Skip the title screen.
    (root / "js/main.js").write_text("""PluginManager.commands = {}; PluginManager.registerCommand = (p, name, f) => { PluginManager.commands[name] = f }
PluginManager.setup($plugins)
for (const step of ['create', 'start', 'stop', 'terminate']) Scene_Title.prototype[step] = function() {}
Scene_Title.prototype.isBusy = () => false
Scene_Title.prototype.update = () => { if (!SceneManager.isSceneChanging()) { DataManager.setupNewGame(); SceneManager.goto(Scene_Map) } }
window.onload = () => { SceneManager.run(Scene_Boot) }""")
    (root / "index.html").write_text((core / "template/index.html").read_text())
    for name, value in data.items(): (root / f"data/{name}.json").write_text(json.dumps(value))
    blank = Image.new("RGBA", (384, 384))
    for name in "IconSet Balloon Shadow1 Shadow2 Damage States Weapons1 Weapons2 Weapons3 ButtonSet Loading".split(): blank.save(root / f"img/system/{name}.png")
    (root / "fonts/gamefont.css").write_text('@font-face { font-family: GameFont; src: local("Arial"), local("Liberation Sans") }')
    view = Image.new("RGB", (816 * 2, 624 * 2), (23, 42, 58))
    d = ImageDraw.Draw(view)
    d.rectangle((0, 700, 1632, 1248), fill=(38, 74, 94))
    for box, color in [((566, 180, 1066, 680), (255, 189, 102)), ((710, 370, 754, 414), (36, 33, 54)), ((878, 370, 922, 414), (36, 33, 54))]: d.ellipse(box, fill=color)
    for box, color in [((746, 500, 886, 570), (36, 33, 54)), ((640, 160, 992, 262), (245, 239, 226)), ((598, 254, 1034, 284), (36, 33, 54))]: d.rectangle(box, fill=color)
    (root / "img/parallaxes").mkdir(); view.resize((816, 624), Image.LANCZOS).save(root / "img/parallaxes/Harbour.png")
    skin.save(root / "img/system/Window.png")

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a): pass
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=folder))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    browser = p.chromium.launch(args=["--mute-audio", "--use-gl=swiftshader", "--enable-unsafe-swiftshader"])
    game, errors = browser.new_page(viewport={"width": 816, "height": 624}), []
    game.on("pageerror", lambda e: errors.append(str(e)))
    game.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
    # Listen to what reaches the voice worker.
    game.add_init_script("""globalThis.heard = []; const post = Worker.prototype.postMessage
Worker.prototype.postMessage = function(m, ...rest) { if (m && m.text) heard.push(m.text); return post.call(this, m, ...rest) }""")
    game.on("requestfailed", lambda r: errors.append("missing " + r.url))
    game.goto(f"http://127.0.0.1:{server.server_port}/index.html")
    game.mouse.click(5, 5)
    try: game.wait_for_function("globalThis.heard.length === 1", timeout=12000)
    except Exception:
        game.screenshot(path=(pictures or Path(".")) / "stuck.png")
        sys.exit(f"The first message was not spoken. {errors} {game.evaluate('SceneManager._scene && SceneManager._scene.constructor.name')}")
    peak = 0
    for i in range(40):
        peak = max(peak, game.evaluate("$gameVariables.value(1)"))
        if pictures: game.screenshot(path=pictures / f"{i:02}.png")
        game.wait_for_timeout(50)
    for _ in range(12):
        game.keyboard.press("Enter", delay=60)
        game.wait_for_timeout(350)
        if game.evaluate("heard.length") == 2: break
    game.wait_for_timeout(1200)
    second = game.evaluate("$gameVariables.value(1)")
    for _ in range(6):
        game.keyboard.press("Enter", delay=60)
        game.wait_for_timeout(250)
    heard, rest, busy = game.evaluate("heard"), game.evaluate("$gameVariables.value(1)"), game.evaluate("$gameMessage.isBusy()")
    game.evaluate("PluginManager.commands.speak({text: 'All aboard.', reading: '2'})")
    game.wait_for_function("$gameVariables.value(1) > 0", timeout=5000)
    game.evaluate("PluginManager.commands.stop()")
    assert game.evaluate("$gameVariables.value(1)") == 0
    version = game.evaluate("Utils.RPGMAKER_NAME + ' ' + Utils.RPGMAKER_VERSION")
    browser.close()
assert not errors, errors
assert heard == HEARD, heard
assert peak > 30 and rest == 0 and not busy, (peak, rest, busy)
print(f"RPG Maker core {version}: messages spoken without their codes, '...' stays silent, mouth variable up to {peak}, stop, Speak command")
