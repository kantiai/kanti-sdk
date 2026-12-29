"""Render the SDK mark for the plug-in browser."""
from playwright.sync_api import sync_playwright
from pathlib import Path
with sync_playwright() as p:
    b=p.chromium.launch(headless=True,args=['--disable-gpu'])
    page=b.new_page(offline=True,viewport={'width':128,'height':128})
    page.set_content('<style>body{margin:0}</style>'+Path('godot/icon.svg').read_text())
    page.locator('svg').screenshot(path='unreal/Kanti/Resources/Icon128.png',omit_background=True)
    b.close()
