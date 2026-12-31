"""Installs the addon in the real Construct 3 web editor, opens example/captain.c3p, previews it and clicks the captain.
Needs the internet, playwright and Pillow. Run it in the games folder: python3 construct/test/editor.py [FOLDER FOR PICTURES]"""
import io, sys, tempfile
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright

here = Path(__file__).resolve().parent.parent
pictures = Path(sys.argv[1]) if len(sys.argv) > 1 else None

def mouth(png):
    image = Image.open(io.BytesIO(png)).convert("RGB")
    return sum(sum(image.getpixel((480, y))) < 160 for y in range(290, 380))

with tempfile.TemporaryDirectory() as profile, sync_playwright() as p:
    browser = p.chromium.launch_persistent_context(profile, viewport={"width": 1400, "height": 900},
        args=["--mute-audio", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
    browser.add_init_script("delete window.showOpenFilePicker")
    page, errors = browser.new_page(), []
    page.on("console", lambda m: errors.append(m.text[:300]) if m.type == "error" and "Kanti" in m.text else None)

    def menu(*names):
        page.get_by_text("Menu", exact=True).first.click()
        for name in names:
            page.wait_for_timeout(500)
            page.locator("ui-menuitem", has_text=name).first.hover()

    def start():
        page.goto("https://editor.construct.net/")
        page.get_by_text("Menu", exact=True).first.wait_for(timeout=40000)
        page.wait_for_timeout(2000)

    start()
    page.get_by_text("No thanks, not now").click(timeout=20000)
    menu("View", "Addon manager")
    page.locator("ui-menuitem", has_text="Addon manager").first.click()
    with page.expect_file_chooser() as chooser:
        page.get_by_text("Install new addon").first.click()
    chooser.value.set_files(here / "kanti-tts.c3addon")
    page.get_by_role("button", name="Install", exact=True).last.click()
    page.get_by_text("Addon install finished").wait_for()
    start()
    menu("Project", "Open")
    with page.expect_file_chooser() as chooser:
        page.locator("ui-menuitem", has_text="Local file").first.click()
    chooser.value.set_files(here / "example/captain.c3p")
    page.get_by_text("Harbour events", exact=True).last.dblclick()
    page.wait_for_timeout(1500)
    if pictures: page.screenshot(path=pictures / "events.png")
    with browser.expect_page() as popup:
        page.keyboard.press("F5")
    game = popup.value
    game.on("pageerror", lambda e: errors.append(str(e)))
    game.set_viewport_size({"width": 960, "height": 600})
    game.wait_for_timeout(5000)
    game.mouse.click(480, 300)
    sizes = []
    for i in range(60):
        shot = game.screenshot()
        sizes.append(mouth(shot))
        if pictures: (pictures / f"{i:02}.png").write_bytes(shot)
        game.wait_for_timeout(50)
    release = page.url
    browser.close()
assert not errors, errors
assert max(sizes) > 50 and sizes[-1] == 6, sizes
print("Construct 3 web editor: addon installed, project opened, preview speaks, mouth from", min(sizes), "to", max(sizes), "pixels and shut at the end")
