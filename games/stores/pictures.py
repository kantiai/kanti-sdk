"""Draws the picture of each repository into stores/previews. Needs playwright and Pillow.
Usage, in the games folder: python3 stores/pictures.py [NAME ...]
Pictures in stores/shots come from the real engines, see each test folder."""
import io, sys, urllib.parse
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright
from repos import REPOS

here = Path(__file__).resolve().parent

def draw(browser, out, width, height, **parts):
    page = browser.new_page(viewport={"width": width, "height": height})
    page.goto((here / "card.html").as_uri() + "?" + urllib.parse.urlencode(parts, quote_via=urllib.parse.quote))
    page.wait_for_load_state("networkidle")
    if page.evaluate("document.body.scrollHeight > innerHeight || document.body.scrollWidth > innerWidth"): print("too big:", out)
    image = Image.open(io.BytesIO(page.screenshot())).convert("RGB")
    page.close()
    out.parent.mkdir(parents=True, exist_ok=True)
    image.quantize(200).save(out, optimize=True)

if __name__ == "__main__":
    with sync_playwright() as p:
        browser = p.chromium.launch()
        for name in sys.argv[1:] or REPOS:
            _, _, _, head, line, code = REPOS[name]
            shot = here / f"shots/{name}.png"
            draw(browser, here / f"previews/{name}.png", 1280, 640, h=head, p=line, c=code, b="The ferry leaves at six.", shot=shot.as_uri() if shot.exists() else "", fit="contain" if name in {"rpgmaker", "renpy"} else "")
        browser.close()
