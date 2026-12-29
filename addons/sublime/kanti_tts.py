"""Kanti Tiny Sublime Text plugin."""
import os
import time
import sublime
import sublime_plugin

from .kanti_engine import DEFAULT_SEED, KantiEmptyTextError, KantiEngine, KantiSpeakerWorker

_worker = None
_build_start = None


def _get_worker():
    global _worker
    if _worker is None:
        settings = sublime.load_settings("KantiTTS.sublime-settings")
        lib_path = settings.get("library_path") or None
        _worker = KantiSpeakerWorker(KantiEngine(lib_path) if lib_path else None)
    return _worker


def _get_seed():
    settings = sublime.load_settings("KantiTTS.sublime-settings")
    return int(settings.get("seed", DEFAULT_SEED))


class KantiReadSelectionCommand(sublime_plugin.TextCommand):
    def run(self, edit):
        parts = []
        for region in self.view.sel():
            if region.empty():
                region = self.view.line(region)
            text = self.view.substr(region).strip()
            if text:
                parts.append(text)
        joined = " ".join(parts)
        if not joined:
            sublime.status_message("Kanti Tiny: selection is empty.")
            return
        try:
            _get_worker().speak(joined, seed=_get_seed())
            sublime.status_message("Kanti Tiny: speaking...")
        except KantiEmptyTextError as exc:
            sublime.status_message(str(exc))


class KantiReadErrorLineCommand(sublime_plugin.TextCommand):
    def run(self, edit):
        window = self.view.window()
        if not window:
            return
        exec_panel = window.find_output_panel("exec")
        if exec_panel:
            content = exec_panel.substr(sublime.Region(0, exec_panel.size()))
            for line in content.splitlines():
                low = line.lower()
                if "error" in low or "failed" in low or "traceback" in low:
                    _get_worker().speak(line.strip(), seed=_get_seed())
                    return
        sel = self.view.sel()
        if sel:
            line = self.view.substr(self.view.line(sel[0])).strip()
            if line:
                _get_worker().speak(line, seed=_get_seed())


class KantiStopSpeakingCommand(sublime_plugin.ApplicationCommand):
    def run(self):
        if _worker is not None:
            _worker.stop()
        sublime.status_message("Kanti Tiny: stopped.")


class KantiBuildAnnouncer(sublime_plugin.EventListener):
    def on_window_command(self, window, command_name, args):
        global _build_start
        if command_name in ("build", "exec"):
            _build_start = time.monotonic()
            sublime.set_timeout(lambda: self._poll_build_done(window, _build_start), 400)

    def _poll_build_done(self, window, started_at):
        if _build_start != started_at:
            return
        settings = sublime.load_settings("KantiTTS.sublime-settings")
        if not settings.get("announce_builds", True):
            return
        panel = window.find_output_panel("exec")
        text = panel.substr(sublime.Region(0, panel.size())) if panel else ""
        if "[Finished in " in text or "[Cancelled]" in text:
            elapsed = time.monotonic() - started_at
            min_sec = float(settings.get("min_build_seconds", 5))
            if elapsed >= min_sec:
                secs = max(1, round(elapsed))
                if "exit code" in text.lower() or "error" in text.lower() or "traceback" in text.lower():
                    _get_worker().speak(f"Build finished with errors after {secs} seconds.", seed=_get_seed())
                else:
                    _get_worker().speak(f"Build finished in {secs} seconds.", seed=_get_seed())
            return
        if time.monotonic() - started_at < 3600:
            sublime.set_timeout(lambda: self._poll_build_done(window, started_at), 500)
