"""One folder per itch.io page: the upload, a talking demo, cover, five pictures and the text of every field.
Usage, in the games folder: python3 stores/itch/build.py OUT [PAGE ...]
Needs playwright, Pillow and the downloads made by package.py."""
import io, math, shutil, sys, zipfile
from functools import partial
from html import escape
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright
here = Path(__file__).resolve().parent
games = here.parent.parent
sys.path[:0] = [str(here.parent), str(games / "web"), str(games / "native"), str(here)]
from bundle import bundle
from kanti_voice import say
from pages import LINK, PAGES
import pictures
from repos import REPOS
from urllib.parse import quote, urlencode

def levels(text, fps):
    pcm = memoryview(say(text).result()).cast("h"); step = 24000 // fps
    return [min(1, 6 * math.sqrt(sum(x * x for x in pcm[i:i + 480]) / 480) / 32768) for i in range(0, len(pcm) - 480, step)]

def cover(browser, out, **parts):
    pictures.draw(browser, out / "cover.png", 630, 500, mode="cover", m=.72, **parts)
    page = browser.new_page(viewport={"width": 630, "height": 500})
    page.goto((here.parent / "card.html").as_uri() + "?" + urlencode(dict(parts, mode="cover", m=0), quote_via=quote))
    frames = []
    for level in levels(parts["b"], 12) + [0] * 12:
        page.evaluate("h => { mouth.setAttribute('height', h); mouth.setAttribute('y', 167 - h / 2) }", 6 + 45 * level)
        frames.append(Image.open(io.BytesIO(page.screenshot())).convert("RGB"))
    page.close()
    colours = frames[0].quantize(64)
    frames = [f.quantize(palette=colours, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(out / "cover.gif", save_all=True, append_images=frames[1:], duration=83, loop=0, optimize=True)

def shot(browser, address, out, after):
    page = browser.new_page(viewport={"width": 1000, "height": 600}, device_scale_factor=1.28)
    page.goto(address); after(page); page.wait_for_timeout(100)
    page.screenshot(path=out); page.close()

def build(name, root, browser):
    page = PAGES[name]; out = root / name; shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    draw = partial(pictures.draw, bg=page["bg"])
    baker = name == "voice-line-baker"; key = "baker" if baker else name
    if baker:
        demo = (games / "baker/kanti-lines.html").read_text().replace("utm_source=baker", "utm_source=itch")
    else:
        demo = (here / "demo.html").read_text().replace("/*VOICE*/", (bundle() + (games / "web/player.js").read_text()).replace("</script", "<\\/script"))
    with zipfile.ZipFile(out / ("voice-line-baker.zip" if baker else "talk-in-the-browser.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("index.html", demo)
        for item in ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]: z.write(games / item, item)
    if not baker: shutil.copy(games / f"dist/kanti-tts-{name}.zip", out)
    if key in REPOS: head, line, code = REPOS[key][3:]
    else: head, line = page["cover"], page["short"]; code = {"godot": 'var voice = KantiSay.new()\nadd_child(voice)\nvoice.<b>speak</b>("The ferry leaves at six.")', "unity": 'await GetComponent&lt;KantiSay>()\n  .<b>Speak</b>("Welcome back, captain.");'}[name]
    cover(browser, out, h=page["cover"], b=page["line"], bg=page["bg"], foot="Free · offline · 254 KB")
    if baker: draw(browser, out / "1.png", 1280, 640, h=head, p=line, c=code, b="The ferry leaves at six." if "ferry" in code else page["line"])
    elif (games / f"stores/shots/{name}.png").exists(): draw(browser, out / "1.png", 1280, 640, mode="wide", h=head, shot=(games / f"stores/shots/{name}.png").as_uri())
    else: draw(browser, out / "1.png", 1280, 640, h=head, p=line, c=code, b="The ferry leaves at six." if "ferry" in code else page["line"])
    temp = out / "index.html"; temp.write_text(demo)
    def type_line(p):
        if baker: p.evaluate("scrollTo(0, 90)")
        else: p.fill("#line", "You found 3 gold keys, Harold!"); p.evaluate("said.textContent = line.value; mouth.setAttribute('height', 44); mouth.setAttribute('y', 145)")
    def bake(p):
        p.click("#make"); p.wait_for_function("!result.hidden && !make.disabled"); p.evaluate("scrollTo(0, document.body.scrollHeight)")
    shot(browser, temp.as_uri(), out / "2.png", type_line)
    draw(browser, out / "3.png", 1280, 640, mode="faces", h="A mouth track for every line" if baker else "The mouth moves with the voice", c=page["mouth"])
    if baker: shot(browser, temp.as_uri(), out / "4.png", bake)
    else: draw(browser, out / "4.png", 1280, 640, h="Any line, while the game runs", p="Names, scores, whatever the player types.", c=page["live"], b="You found 3 gold keys, Harold!")
    if baker: draw(browser, out / "5.png", 1280, 640, h="For any game engine", p="Godot, Unity, Unreal, GameMaker, RPG Maker, Ren'Py, Roblox, Fortnite islands.", c="kt_0001_Mira.wav\nkt_0002_Theo.wav\nkt_0003_Mira.wav\nlines.json\nKantiLines.luau\nkanti_lines.verse", b="Captain, the light is out.")
    else: draw(browser, out / "5.png", 1280, 640, mode="size", h="Smaller than six seconds of WAV")
    temp.unlink()
    links = f'<p><a href="{escape(LINK.format(""))}">Hear more and see how it works</a> · <a href="{escape(LINK.format("for-products/"))}">A voice of your own</a> · <a href="https://github.com/kantiai/{REPOS[key][0] if key in REPOS else "kanti-tts-" + key}">Source on GitHub</a></p>'
    (out / "description.html").write_text(page["body"] + "\n" + links + "\n")
    (out / "FIELDS.md").write_text(FIELDS.format(name=name, upload="`voice-line-baker.zip`: tick **This file will be played in the browser**" if baker else f"`talk-in-the-browser.zip`: tick **This file will be played in the browser**\n- `kanti-tts-{name}.zip`: the download. Set its display name to **{page['title']} 1.0.1** and tick {'Windows, macOS, Linux and Android' if name == 'unity' else 'Windows, macOS and Linux'}",
        size="1000 x 860" if baker else "640 x 600", **{k: page[k] for k in ["title", "short", "tags"]}))
    sizes = {p.name: p.stat().st_size // 1024 for p in sorted(out.iterdir())}
    assert sizes["cover.gif"] < 3000, sizes
    print(name, sizes)

FIELDS = """# itch.io: {title}

New project: https://itch.io/game/new

| Field | Value |
|---|---|
| Title | {title} |
| Project URL | {name} |
| Short description or tagline | {short} |
| Classification | Tools |
| Kind of project | HTML |
| Release status | Released |
| Pricing | $0 or donate |
| Description | paste `description.html` in the HTML view of the editor |
| Tags | {tags} |
| AI generation disclosure | Yes: tick Graphics, Sound, Text & Dialogue and Code |
| Average session | leave empty |
| Languages | English |
| Inputs | Keyboard, Mouse, Touchscreen |
| Community | Comments |
| Visibility | Draft first, then Public |

Uploads:

- {upload}

Embed options: **Embed in page**, {size}, **Mobile friendly** on, **Automatically start on page load** on, fullscreen button off, scrollbars on.

Cover image: `cover.gif` (it talks). If the form refuses it, `cover.png`. Screenshots: `1.png` to `5.png` in this order.
"""

if __name__ == "__main__":
    root = Path(sys.argv[1]).resolve()
    with sync_playwright() as p:
        browser = p.chromium.launch()
        for name in sys.argv[2:] or PAGES: build(name, root, browser)
        browser.close()
