"""Runs the component example/Guide.ts in the real Cocos engine in Chromium: a click, a line to its end, a moving mouth, stop.

Usage, in the games folder: python3 cocos/test/engine.py ENGINE
ENGINE is a clone of github.com/cocos/cocos-engine (3.8.8) after `npm install --omit=dev --ignore-scripts`. Needs playwright."""
import functools, http.server, json, subprocess, sys, tempfile, threading
from pathlib import Path
from playwright.sync_api import sync_playwright

engine = Path(sys.argv[1]).resolve()
built = engine / "bin/kanti-test/cc.js"
BUILD = """
const {buildEngine} = require(process.argv[1] + '/node_modules/@cocos/ccbuild')
buildEngine({engine: process.argv[1], out: process.argv[1] + '/bin/kanti-test', moduleFormat: 'iife', mode: 'BUILD', platform: 'HTML5',
  features: ['base', '2d', 'ui', 'gfx-webgl', 'audio', 'legacy-pipeline']}).catch(e => { console.error(e); process.exit(1) })"""
COMPILE = """
const ts = require(process.argv[1] + '/node_modules/typescript')
const code = require('fs').readFileSync(process.argv[2], 'utf8')
console.log('(function(require,exports){' + ts.transpileModule(code, {compilerOptions: {module: 'commonjs', target: 'es2017'}}).outputText + '\\n})(()=>ccm,{})')"""
PAGE = """<!doctype html><meta charset="utf-8"><style>body{margin:0}</style>
<div id="GameDiv" style="width:640px;height:400px"><div id="Cocos3dGameContainer"><canvas id="GameCanvas" width="640" height="400"></canvas></div></div>
<script type="importmap">{"imports":{"virtual:///prerequisite-imports/internal":"data:text/javascript,","virtual:///prerequisite-imports/main":"data:text/javascript,"}}</script>
<script src="cc.js"></script><script src="KantiTiny.js"></script><script src="guide.js"></script>
<script>
const levels = [];
(async () => {
  const cc = ccm, layer = cc.Layers.Enum.UI_2D
  await cc.game.init({debugMode: 1, settingsPath: '', overrideSettings: {
    screen: {designResolution: {width: 640, height: 400, policy: 4}}, engine: {builtinAssets: []},
    assets: {server: '', importBase: '', nativeBase: '', remoteBundles: [], subpackages: [], preloadBundles: [], projectBundles: []}}})
  await cc.game.run(() => {})
  const node = (name, parent, width, height) => {
    const made = new cc.Node(name); made.layer = layer; parent.addChild(made)
    made.addComponent(cc.UITransform).setContentSize(width, height); return made
  }
  const scene = new cc.Scene('talk'), canvas = node('Canvas', scene, 640, 400), eye = node('Camera', canvas, 1, 1)
  const camera = eye.addComponent(cc.Camera); eye.setPosition(0, 0, 1000)
  Object.assign(camera, {projection: cc.Camera.ProjectionType.ORTHO, orthoHeight: 200, near: 0, far: 2000, visibility: layer})
  canvas.addComponent(cc.Canvas).cameraComponent = camera
  window.guide = node('Guide', canvas, 300, 300); window.mouth = node('Mouth', guide, 60, 60)
  guide.on('loudness', level => levels.push([level, mouth.scale.y]))
  guide.addComponent('Guide'); cc.director.runSceneImmediate(scene); window.ready = cc.VERSION || cc.ENGINE_VERSION
})().catch(error => { window.ready = 'FAILED ' + (error && error.stack || error) })
</script>"""

if not built.exists():
    config = engine / "babel.config.js"  # only for the engine's own unit tests, and it stops this build
    if config.exists(): config.rename(engine / "babel.config.off")
    subprocess.run(["node", "-e", BUILD, str(engine)], check=True, stdout=subprocess.DEVNULL)

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *_): pass

with tempfile.TemporaryDirectory(dir=engine) as folder, sync_playwright() as p:
    web = Path(folder)
    (web / "cc.js").write_bytes(built.read_bytes()); (web / "KantiTiny.js").write_bytes(Path("cocos/KantiTiny.js").read_bytes())
    (web / "guide.js").write_text(subprocess.check_output(["node", "-e", COMPILE, str(engine), "cocos/example/Guide.ts"], text=True))
    (web / "index.html").write_text(PAGE)
    for name in ["internal", "main"]:
        (web / "assets" / name).mkdir(parents=True); (web / "assets" / name / "index.js").write_text("")
        (web / "assets" / name / "config.json").write_text(json.dumps({"importBase": "import", "nativeBase": "native", "name": name, "deps": [], "uuids": [],
            "paths": {}, "scenes": {}, "packs": {}, "versions": {"import": [], "native": []}, "redirect": [], "debug": False, "types": [], "extensionMap": {}}))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=folder))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    browser = p.chromium.launch(args=["--mute-audio", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 640, "height": 400}); errors = []
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
    page.wait_for_function("window.ready", timeout=30000); version = page.evaluate("ready")
    assert not str(version).startswith("FAILED"), version
    page.wait_for_timeout(300); assert page.evaluate("levels.length") == 0
    page.mouse.click(320, 200)
    page.wait_for_function("levels.some(l => l[0] > 0.5) && levels.at(-1)[0] === 0 && Math.abs(mouth.scale.y - 0.1) < 1e-6", timeout=15000)
    peak, mouth = page.evaluate("[Math.max(...levels.map(l => l[0])), Math.max(...levels.map(l => l[1]))]")
    page.mouse.click(320, 200); page.wait_for_timeout(500); page.evaluate("guide.destroy()"); page.wait_for_timeout(200)
    count = page.evaluate("levels.length"); page.wait_for_timeout(500)
    assert peak > 0.9 and mouth > 1 and page.evaluate("levels.length") == count and not errors, (peak, mouth, errors)
    print(f"Cocos engine {version}: click, line to its end, loudness {peak:.2f}, mouth {mouth:.2f}, silent after destroy")
    browser.close(); server.shutdown()
