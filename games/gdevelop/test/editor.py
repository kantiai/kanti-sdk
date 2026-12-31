"""Opens example/captain.json in the real GDevelop web editor, presses Preview and clicks the captain.
Needs the internet and playwright. Run it in the games folder: python3 gdevelop/test/editor.py [FOLDER FOR PICTURES]"""
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

project = Path(__file__).resolve().parent.parent / "example/captain.json"
pictures = Path(sys.argv[1]) if len(sys.argv) > 1 else None
address = "https://raw.githubusercontent.com/kantiai/kanti-tts-gdevelop/main/example/captain.json"

with sync_playwright() as p:
    browser = p.chromium.launch(args=["--mute-audio", "--use-gl=swiftshader", "--enable-unsafe-swiftshader"])
    context = browser.new_context(viewport={"width": 1400, "height": 900})
    context.route(address, lambda r: r.fulfill(body=project.read_bytes(), content_type="application/json", headers={"access-control-allow-origin": "*"}))
    page, errors = context.new_page(), []
    page.goto("https://editor.gdevelop.io/?project=" + address)
    page.wait_for_function("document.title.includes('captain')", timeout=60000)
    page.wait_for_timeout(1500)
    page.get_by_text("Harbour (Events)").first.click()
    page.wait_for_timeout(2500)
    if pictures: page.screenshot(path=pictures / "events.png")
    with page.expect_popup(timeout=45000) as popup:
        page.get_by_role("button", name="Preview", exact=True).first.click()
    game = popup.value
    game.on("pageerror", lambda e: errors.append(str(e)))
    game.set_viewport_size({"width": 960, "height": 600})
    game.wait_for_function("globalThis.gdjs && gdjs.__kantiTiny", timeout=30000)
    game.wait_for_timeout(1000)
    game.mouse.click(480, 300)
    states = []
    for i in range(60):
        states.append(game.evaluate("[gdjs.__kantiTiny.level, gdjs.__kantiTiny.speaking, gdjs.__kantiTiny.error]"))
        if pictures: game.screenshot(path=pictures / f"{i:02}.png")
        game.wait_for_timeout(80)
    browser.close()
assert not errors, errors
assert max(s[0] for s in states) > .5 and any(s[1] for s in states) and states[-1] == [0, False, ""], states
print(f"GDevelop web editor: project opened, preview speaks, loudness up to {max(s[0] for s in states):.2f}, ends by itself")
