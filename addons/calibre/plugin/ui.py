"""Calibre toolbar GUI action exporting selected ebook chapters to offline Kanti Tiny WAV audio."""
import os
import threading
import zipfile

try:
    from calibre.gui2.actions import InterfaceAction
    from calibre.gui2 import info_dialog, choose_dir
except ImportError:
    class InterfaceAction:
        pass

from calibre_plugins.kanti_tts.kanti_calibre import KantiCalibreEngine


def _extract_book_chapters(db, book_id, mi):
    """Extract text chapters from EPUB/TXT/HTML formats when present, else metadata summary."""
    chapters = []
    formats = {f.upper() for f in (db.formats(book_id) or ())}
    if "EPUB" in formats:
        epub_path = db.format_abspath(book_id, "EPUB")
        if epub_path and os.path.isfile(epub_path):
            with zipfile.ZipFile(epub_path, "r") as zf:
                names = sorted(
                    n for n in zf.namelist()
                    if n.lower().endswith((".xhtml", ".html", ".htm")) and not n.startswith("__MACOSX")
                )
                for idx, name in enumerate(names, 1):
                    body = zf.read(name).decode("utf-8", errors="replace")
                    title = os.path.splitext(os.path.basename(name))[0] or f"chapter_{idx:02d}"
                    chapters.append((title, body))
    elif "TXT" in formats:
        txt_path = db.format_abspath(book_id, "TXT")
        if txt_path and os.path.isfile(txt_path):
            with open(txt_path, "r", encoding="utf-8", errors="replace") as f:
                chapters.append((mi.title or "book", f.read()))
    elif "HTML" in formats:
        html_path = db.format_abspath(book_id, "HTML")
        if html_path and os.path.isfile(html_path):
            with open(html_path, "r", encoding="utf-8", errors="replace") as f:
                chapters.append((mi.title or "book", f.read()))

    if not chapters:
        summary = f"{mi.title} by {', '.join(mi.authors)}. {mi.comments or ''}".strip()
        chapters.append((mi.title or "book", summary))
    return chapters


class KantiAction(InterfaceAction):
    name = "Kanti Tiny Audiobook"
    action_spec = ("Kanti Tiny Audiobook", None, "Export selected ebook text to offline 24 kHz WAV audio", None)

    def genesis(self):
        icon = get_icons("icon.png", "Kanti Tiny Audiobook") if "get_icons" in globals() else None
        if icon is not None:
            self.qaction.setIcon(icon)
        self.qaction.triggered.connect(self.export_selected)

    def export_selected(self):
        rows = self.gui.library_view.selectionModel().selectedRows()
        if not rows:
            info_dialog(self.gui, "Kanti Tiny", "Select a book first.", show=True)
            return
        out_dir = choose_dir(self.gui, "kanti-calibre-out", "Choose folder for WAV chapters")
        if not out_dir:
            return
        db = self.gui.current_db.new_api
        book_id = self.gui.library_view.model().id(rows[0])
        mi = db.get_metadata(book_id)
        chapters = _extract_book_chapters(db, book_id, mi)

        def _worker():
            eng = KantiCalibreEngine()
            eng.render_chapters_to_wav(chapters, out_dir)

        threading.Thread(target=_worker, daemon=True).start()
        info_dialog(
            self.gui,
            "Kanti Tiny",
            f"Rendering {len(chapters)} offline WAV chapter(s) into {out_dir}.",
            show=True,
        )
