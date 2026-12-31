"""Runs the packaged add-on inside the real Anki, with no window.

QT_QPA_PLATFORM=offscreen python anki_host.py kanti-tts.ankiaddon EMPTY_FOLDER   (needs: pip install aqt[qt6])
"""
import os, sys, time, wave

pkg, base = map(os.path.abspath, sys.argv[1:3])
import anki.lang, aqt

import zipfile
from pathlib import Path
from aqt.profiles import ProfileManager

zipfile.ZipFile(pkg).extractall(base + "/addons21/kanti_tts")
# A first run asks for the language in a window, so make the profile here.
anki.lang.set_lang("en")
pm = ProfileManager(Path(base)); pm.setupMeta(); pm.setLang("en"); pm.create("Test"); pm.db.close()

app = aqt._run(["anki", "-b", base, "-p", "Test", "-l", "en"], exec=False)
mw = aqt.mw

def wait(ok, what, limit=40):
    end = time.time() + limit
    while not ok():
        app.processEvents(); time.sleep(0.01)
        assert time.time() < end, "timeout: " + what

wait(lambda: mw is not None and mw.col is not None, "open collection")
print("Anki", anki.buildinfo.version if hasattr(anki, "buildinfo") else "", "add-ons", mw.addonManager.allAddons())
col = mw.col
basic, cloze = col.models.by_name("Basic"), col.models.by_name("Cloze")
deck = col.decks.id("Default")
def add(model, *fields):
    n = col.new_note(model)
    for i, f in enumerate(fields): n.fields[i] = f
    col.add_note(n, deck); return n.id
a = add(basic, "<b>Hello &amp; welcome.</b>", "back"); b = add(cloze, "The capital of France is {{c1::Paris::city}}."); c = add(basic, "<img src=x.png>", "picture only")

browser = aqt.dialogs.open("Browser", mw); browser.search_for(""); wait(lambda: browser.table.len() >= 3, "browser list")
browser.table.select_all(); wait(lambda: len(browser.selected_notes()) == 3, "selection")
action = next(x for x in browser.form.menuEdit.actions() if "Kanti Tiny" in x.text())
warnings = []; import aqt.utils; aqt.utils.showWarning = lambda t, **k: warnings.append(t); tips = []; aqt.utils.tooltip = lambda t, **k: tips.append(t)
action.trigger(); wait(lambda: tips or warnings, "audio")
assert not warnings, warnings
print("said:", tips[0]); assert "2 note(s)" in tips[0] and "1 had no text" in tips[0]
front, text = col.get_note(a)["Front"], col.get_note(b)["Text"]
assert front.startswith("<b>Hello &amp; welcome.</b> [sound:kanti_") and "{{c1::Paris::city}}" in text and "[sound:kanti_" in text
for f in (front, text):
    w = wave.open(os.path.join(col.media.dir(), f.split("[sound:")[1][:-1])); assert w.getframerate() == 24000 and w.getnframes() > 12000
# One Undo takes the whole batch back, one Redo brings it again. (The media check below empties this list.)
assert col.undo_status().undo == "Kanti Tiny audio"; col.undo()
assert "[sound:" not in col.get_note(a)["Front"] + col.get_note(b)["Text"]; col.redo()
assert col.get_note(a)["Front"] == front
sys.path.insert(0, base + "/addons21"); from kanti_tts.kanti_anki import strip_card_html
assert strip_card_html(text) == "The capital of France is Paris."
missing = col.media.check(); assert list(missing.missing) == ["x.png"] and not missing.unused, missing
print("cards play:", col.get_card(col.find_cards(f"nid:{a}")[0]).question_av_tags())
tips.clear(); action.trigger(); wait(lambda: tips, "second run"); assert col.get_note(a)["Front"] == front, "a second run must not add a second sound"
print("PASS anki: menu, basic and cloze notes, empty note, second run and undo work in the real program"); os._exit(0)
