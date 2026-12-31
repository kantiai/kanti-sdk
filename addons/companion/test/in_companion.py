"""The real Companion: import the module, add the connection, give a button the action Say, press it, and record the sound card."""
import os
import pathlib
import subprocess
import sys
import time
import urllib.request

from playwright.sync_api import sync_playwright

top = next(p for p in pathlib.Path(os.environ["RUNNER_TEMP"]).iterdir() if (p / "companion_headless.sh").exists())
config = pathlib.Path(os.environ["RUNNER_TEMP"]) / "config"
config.mkdir(exist_ok=True)
server = subprocess.Popen(["bash", str(top / "companion_headless.sh"), "--config-dir", str(config), "--admin-address", "127.0.0.1", "--admin-port", "8000"],
                          stdout=open("companion.log", "w"), stderr=subprocess.STDOUT)
try:
    for _ in range(90):
        try:
            urllib.request.urlopen("http://127.0.0.1:8000/")
            break
        except OSError:
            time.sleep(1)
    with sync_playwright() as p:
        page = p.chromium.launch().new_page(viewport={"width": 1360, "height": 800})
        page.set_default_timeout(15000)
        step = 0

        def shot(name):
            global step
            step += 1
            page.screenshot(path=f"{step}-{name}.png")

        def shut():  # the windows that greet a new user
            for _ in range(3):
                if page.get_by_text("Welcome to Companion").or_(page.get_by_text("What's New in Companion")).first.is_visible():
                    page.mouse.click(1047, 64)
                    time.sleep(1)

        try:
            page.goto("http://127.0.0.1:8000/modules")
            time.sleep(4)
            shut()
            page.locator("input[type=file]").first.set_input_files(sys.argv[1])
            time.sleep(5)
            page.goto("http://127.0.0.1:8000/connections")
            time.sleep(3)
            shut()
            page.get_by_placeholder("Search").last.fill("Kanti")
            time.sleep(2)
            shot("search")
            page.get_by_role("button", name="Add", exact=True).first.click()
            time.sleep(2)
            shot("add")
            page.get_by_role("button", name="Add", exact=True).last.click()
            time.sleep(6)
            shut()
            shot("connection")
            page.goto("http://127.0.0.1:8000/buttons/1")
            time.sleep(4)
            shut()
            shot("buttons")
            page.mouse.click(404, 453)
            time.sleep(2)
            shot("cell")
            print(page.locator("body").inner_text()[-1500:])
            page.get_by_text("Regular button", exact=True).first.click()
            time.sleep(3)
            shot("button")
            page.get_by_text("+ Add action").first.click()
            page.keyboard.type("Say", delay=80)
            time.sleep(1.5)
            shot("actions")
            page.keyboard.press("Enter")
            time.sleep(2)
            shot("say")
            line = page.locator("input, textarea, [contenteditable=true]").filter(visible=True)
            print([(e.evaluate("x => x.outerHTML.slice(0, 160)")) for e in line.all()])
            recorder = subprocess.Popen(["parec", "--latency-msec=30", "-d", "out.monitor", "--raw", "--format=s16le", "--rate=24000", "--channels=1"], stdout=open("a.raw", "wb"))
            time.sleep(1)
            page.get_by_role("button", name="Test").first.click()
            time.sleep(5)
            shot("pressed")
            recorder.terminate()
            subprocess.run([sys.executable, str(pathlib.Path(__file__).parent / "heard.py"), "a.raw", "0.8"], check=True)
            print("Companion: PASS")
        except Exception:
            shot("problem")
            print(page.inner_text("body")[:2500])
            raise
finally:
    server.terminate()
    print(open("companion.log").read()[-3000:])
