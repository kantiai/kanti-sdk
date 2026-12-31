"""Runs the JavaScript build in a real browser without a window. Needs playwright."""
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(offline=True)
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.set_content("<title>wait</title>")
    page.add_script_tag(content=Path(sys.argv[1]).read_text(encoding="utf-8"))
    try:
        page.wait_for_function("document.title === '50/50'", timeout=60000)
    except Exception:
        sys.exit(f"failed: {errors}")
    assert not errors, errors
    print(f"Haxe JavaScript in Chromium {browser.version}: 50/50, loudness, blank text")
    browser.close()
