"""Anki add-on entry point: batch-generates offline Kanti Tiny WAV audio for selected cards."""
import re
from .kanti_anki import DEFAULT_SEED, KantiAnkiEngine

_ENGINE = None
_KANTI_TAG_RE = re.compile(r"\s*\[sound:kanti_[0-9a-f]+\.wav\]")


def _get_engine():
    global _ENGINE
    if _ENGINE is None:
        _ENGINE = KantiAnkiEngine()
    return _ENGINE


def _generate_for_notes(mw, note_ids):
    cfg = mw.addonManager.getConfig(__name__) or {}
    src_field = cfg.get("source_field", "Front")
    dst_field = cfg.get("target_field", "Audio")
    seed = int(cfg.get("seed", DEFAULT_SEED))
    media_dir = mw.col.media.dir()
    engine = _get_engine()

    updated = 0
    for nid in note_ids:
        note = mw.col.get_note(nid)
        if src_field not in note:
            continue
        raw = note[src_field]
        try:
            _fname, tag, _path = engine.generate_card_audio(raw, media_dir, seed=seed)
        except Exception:
            continue
        if dst_field in note:
            note[dst_field] = tag
        else:
            cleaned_raw = _KANTI_TAG_RE.sub("", raw).rstrip()
            note[src_field] = f"{cleaned_raw} {tag}"
        mw.col.update_note(note)
        updated += 1
    return updated


try:
    from aqt import gui_hooks, mw
    from aqt.qt import QAction
    from aqt.utils import tooltip

    def _on_browser_menus_init(browser):
        action = QAction("Generate Kanti Tiny Audio for Selected Notes", browser)
        def _run():
            nids = browser.selected_notes()
            if not nids:
                tooltip("Select at least one note first.")
                return
            count = _generate_for_notes(mw, nids)
            tooltip(f"Kanti Tiny generated offline audio for {count} note(s).")
        action.triggered.connect(_run)
        browser.form.menuEdit.addAction(action)

    gui_hooks.browser_menus_did_init.append(_on_browser_menus_init)
except ImportError:
    pass
