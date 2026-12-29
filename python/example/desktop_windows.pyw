"""Kanti Tiny in a window, for Windows. Needs only Python with Tkinter and `pip install kanti-tts`."""
import ctypes
import os
import tempfile
import threading
import time
import tkinter as tk
import wave
import winsound
from math import hypot
from queue import Empty, Queue
from tkinter import filedialog, font

from kanti_tts import sample_rate, say

PAGE, CARD, LINE, SOFT = "#F8FAFC", "#FFFFFF", "#E2E8F0", "#F1F5F9"
INK, MUTED, EMERALD = "#0B1220", "#526075", "#047857"
STAGE, WELL, RULE, QUIET = "#0A101D", "#111A2E", "#1E293B", "#94A3B8"
GREEN, GREEN_HOVER, BAR = "#34D399", "#6EE7B7", "#475569"
EXAMPLES = (("Coffee", "Your coffee is ready. The filter needs cleaning soon."),
            ("Battery low", "The battery is at ten percent. Please plug in the charger."),
            ("A question", "Did you remember to lock the back door?"))


def mix(a, b, t):
    """The colour between a and b."""
    pair = zip(bytes.fromhex(a[1:]), bytes.fromhex(b[1:]))
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in pair)


def cover(distance):
    """How much of a pixel lies inside an edge at this distance."""
    return min(1.0, max(0.0, 0.5 - distance))


def paint(width, height, colour):
    """A picture from a function of x and y. Tk draws curves without smoothing, so the round parts are made here."""
    image = tk.PhotoImage(width=width, height=height)
    image.put(" ".join("{" + " ".join(colour(x + .5, y + .5) for x in range(width)) + "}" for y in range(height)))
    return image


def rounded(width, height, radius, fill, behind, border=None, thick=1):
    def colour(x, y):
        qx, qy = abs(x - width / 2) - width / 2 + radius, abs(y - height / 2) - height / 2 + radius
        d = hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - radius
        if border is None:
            return mix(behind, fill, cover(d))
        return mix(mix(behind, border, cover(d)), fill, cover(d + thick))
    return paint(width, height, colour)


def to_line(x, y, x1, y1, x2, y2):
    dx, dy = x2 - x1, y2 - y1
    t = min(1, max(0, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy)))
    return hypot(x - x1 - t * dx, y - y1 - t * dy)


def logo(size, behind):
    k = 1024 / size
    letter = ((345, 295, 345, 729), (598, 290, 375, 512), (398, 490, 598, 734))
    sound = ((713, 460, 713, 564), (791, 385, 791, 639), (869, 440, 869, 584))

    def colour(x, y):
        x, y = x * k, y * k
        q = [max(abs(v - 512) - 288, 0) for v in (x, y)]
        c = mix(behind, "#111827", cover((hypot(*q) - 224) / k))
        c = mix(c, "#FFFFFF", cover((min(to_line(x, y, *s) for s in letter) - 45) / k))
        return mix(c, GREEN, cover((min(to_line(x, y, *s) for s in sound) - 23) / k))
    return paint(size, size, colour)


class Press(tk.Canvas):
    """A button that is drawn, takes the keyboard focus and answers to Enter and Space."""

    def __init__(self, parent, width, height, behind, command):
        super().__init__(parent, width=width, height=height, bg=behind, highlightthickness=0, takefocus=1, cursor="hand2")
        self.command, self.over, self.enabled = command, False, True
        self.bind("<Enter>", lambda e: self.hover(True))
        self.bind("<Leave>", lambda e: self.hover(False))
        for key in ("<FocusIn>", "<FocusOut>"):
            self.bind(key, lambda e: self.draw())
        for key in ("<ButtonRelease-1>", "<Return>", "<space>"):
            self.bind(key, self.press)

    def hover(self, over):
        self.over = over
        self.draw()

    def press(self, event):
        inside = 0 <= event.x < self.winfo_width() and 0 <= event.y < self.winfo_height()
        if self.enabled and (event.type != tk.EventType.ButtonRelease or inside):
            self.command()
        return "break"

    def enable(self, on):
        self.enabled = on
        self.config(takefocus=int(on), cursor="hand2" if on else "arrow")
        self.draw()

    def has_focus(self):
        return self.focus_displayof() is self


class Pill(Press):
    def __init__(self, parent, text, face, height, looks, behind, command):
        self.text, self.face, self.looks = text, face, looks
        width = face.measure(text) + height
        super().__init__(parent, width, height, behind, command)
        ink, fill, hover, border, ring = looks
        self.faces = {name: rounded(width, height, height / 2, f, behind, b, t) for name, f, b, t in (
            ("rest", fill, border, 1), ("over", hover, border, 1), ("focus", hover, ring, 2))}
        self.middle, self.off = (width / 2, height / 2), mix(ink, behind, .6)
        self.draw()

    def draw(self):
        self.delete("all")
        name = "rest" if not self.enabled else "focus" if self.has_focus() else "over" if self.over else "rest"
        self.create_image(0, 0, image=self.faces[name], anchor="nw")
        self.create_text(*self.middle, text=self.text, font=self.face, fill=self.looks[0] if self.enabled else self.off)


class Round(Press):
    """The green button: play, or stop while it speaks."""

    def __init__(self, parent, size, behind, command):
        super().__init__(parent, size, size, behind, command)
        self.playing = False
        r = size / 2

        def face(fill, ring, stop):
            def colour(x, y):
                c = mix(behind, ring, cover(hypot(x - r, y - r) - r + 1))
                c = mix(c, fill, cover(hypot(x - r, y - r) - r + size * .055))
                if stop:
                    d = max(abs(x - r), abs(y - r)) - size * .13
                else:   # a triangle, a little to the right so that it looks centred
                    px, py, half = x - r + size * .11, abs(y - r), size * .17
                    d = max(-px, (px * half + py * size * .3 - half * size * .3) / hypot(half, size * .3))
                return mix(c, STAGE, cover(d))
            return paint(size, size, colour)
        self.faces = {(kind, stop): face(fill, ring, stop) for stop in (False, True) for kind, fill, ring in (
            ("rest", GREEN, behind), ("over", GREEN_HOVER, behind), ("focus", GREEN, "#FFFFFF"), ("off", BAR, behind))}
        self.draw()

    def draw(self):
        self.delete("all")
        kind = "off" if not self.enabled else "focus" if self.has_focus() else "over" if self.over else "rest"
        self.create_image(0, 0, image=self.faces[kind, self.playing], anchor="nw")


class App:
    def __init__(self, root):
        self.root = root
        self.k = k = root.winfo_fpixels("1i") / 96
        self.folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.clip = os.path.join(self.folder.name, "kanti.wav")
        self.done, self.samples, self.said = Queue(), None, None
        self.busy, self.started, self.after_make, self.lit = False, None, None, 0
        have = set(font.families(root))

        def face(px, bold=False, names=("Segoe UI Variable Text", "Segoe UI")):
            name = next((n for n in names if n in have), "Segoe UI")
            return font.Font(root, family=name, size=-round(px * k), weight="bold" if bold else "normal")
        show = ("Segoe UI Variable Display", "Segoe UI")
        mono = ("Cascadia Mono", "Consolas")
        self.small, self.strong, self.mono = face(13), face(14, True), face(13, names=mono)

        root.title("Kanti Tiny")
        root.configure(bg=PAGE)
        root.geometry(f"{self.px(780)}x{self.px(540)}")
        root.minsize(self.px(600), self.px(500))
        self.icon = logo(64, PAGE)
        root.iconphoto(True, self.icon)

        self.page = tk.Canvas(root, bg=PAGE, highlightthickness=0)
        self.page.pack(fill="both", expand=True)
        self.mark = logo(self.px(40), PAGE)
        self.title = face(22, True, show)
        r = self.px(18)
        self.corners = {name: rounded(2 * r, 2 * r, r, fill, PAGE, border) for name, fill, border in (
            ("card", CARD, LINE), ("stage", STAGE, None))}
        self.radius = r

        self.text = tk.Text(self.page, wrap="word", bg=CARD, fg=INK, insertbackground=EMERALD, insertwidth=self.px(2),
                            selectbackground="#A7F3D0", selectforeground=INK, relief="flat", bd=0, highlightthickness=0,
                            font=face(24, True, show), spacing2=self.px(4), undo=True, yscrollcommand=self.scrolled)
        self.thumb = tk.Frame(self.page, bg="#CBD5E1")
        self.text.insert("1.0", EXAMPLES[0][1])
        light = (INK, CARD, SOFT, "#CBD5E1", EMERALD)
        dark = ("#F8FAFC", WELL, RULE, "#334155", GREEN)
        self.chips = [Pill(self.page, name, self.small, self.px(34), light, CARD, lambda s=sentence: self.example(s))
                      for name, sentence in EXAMPLES]
        self.play = Round(self.page, self.px(60), STAGE, self.toggle)
        self.save = Pill(self.page, "Save WAV", self.small, self.px(34), dark, STAGE, self.save_wav)

        self.page.bind("<Configure>", lambda e: self.layout())
        self.text.bind("<<Modified>>", self.edited)
        self.text.bind("<Tab>", lambda e: self.move(e.widget.tk_focusNext()))
        root.bind("<Control-Return>", lambda e: self.toggle())
        self.text.bind("<Control-Return>", lambda e: (self.toggle(), "break")[1])
        root.bind("<Control-s>", lambda e: self.save_wav())
        root.bind("<Escape>", lambda e: self.stop())
        root.protocol("WM_DELETE_WINDOW", self.close)
        self.say_status("Press play, or Ctrl+Enter.")
        self.text.focus_set()

    def px(self, n):
        return round(n * self.k)

    def move(self, widget):
        widget.focus_set()
        return "break"

    # ---- drawing

    def panel(self, name, x1, y1, x2, y2, fill, border):
        """A rounded box of any size: four cut corners and straight edges."""
        c, r, image = self.page, self.radius, self.corners[name]
        c.create_rectangle(x1, y1, x2 - 1, y2 - 1, fill=fill, outline=border)
        for dx, dy, x, y in ((0, 0, x1, y1), (r, 0, x2 - r, y1), (0, r, x1, y2 - r), (r, r, x2 - r, y2 - r)):
            key = (name, dx, dy)
            if key not in self.corners:
                part = tk.PhotoImage(width=r, height=r)
                part.tk.call(part, "copy", image, "-from", dx, dy, dx + r, dy + r)
                self.corners[key] = part
            c.create_image(x, y, image=self.corners[key], anchor="nw")

    def layout(self):
        c, p = self.page, self.px
        w, h = c.winfo_width(), c.winfo_height()
        left, right, inner = p(28), w - p(28), p(24)
        stage = h - p(28) - p(176)
        c.delete("all")
        c.create_image(left, p(24), image=self.mark, anchor="nw")
        c.create_text(left + p(52), p(44), text="Kanti Tiny", font=self.title, fill=INK, anchor="w")
        c.create_text(right, p(44), text="254 KB, runs on this PC", font=self.mono, fill=MUTED, anchor="e")

        self.panel("card", left, p(84), right, stage - p(16), CARD, LINE)
        c.create_text(left + inner, p(110), text="Your text, in English", font=self.strong, fill=INK, anchor="w")
        self.count = c.create_text(right - inner, p(110), font=self.mono, fill=MUTED, anchor="e")
        chips = stage - p(16) - p(20) - p(34)
        c.create_window(left + inner, p(134), window=self.text, anchor="nw",
                        width=right - left - 2 * inner, height=max(p(40), chips - p(16) - p(134)))
        x = left + inner
        for chip in self.chips:
            c.create_window(x, chips, window=chip, anchor="nw")
            x += int(chip["width"]) + p(8)

        self.panel("stage", left, stage, right, h - p(28), STAGE, STAGE)
        c.create_window(left + inner, stage + p(28), window=self.play, anchor="nw")
        self.wave_box = (left + inner + p(60) + p(20), stage + p(58), right - inner)
        rule = stage + p(116)
        c.create_line(left + inner, rule, right - inner, rule, fill=RULE)
        foot = rule + p(30)
        self.status = c.create_text(left + inner, foot, text=self.message, font=self.small, fill=QUIET, anchor="w")
        c.create_window(right - inner, foot, window=self.save, anchor="e")
        self.clock = c.create_text(right - inner - int(self.save["width"]) - p(16), foot, font=self.mono, fill="#F8FAFC", anchor="e")
        self.show_count()
        self.draw_wave()

    def scrolled(self, first, last):
        """A slim mark beside the text shows where you are when it does not all fit."""
        first, last = float(first), float(last)
        if last - first >= 1:
            self.thumb.place_forget()
        else:
            top, tall = self.text.winfo_y(), self.text.winfo_height()
            self.thumb.place(x=self.page.winfo_width() - self.px(28 + 13), y=top + round(tall * first),
                             width=self.px(4), height=max(self.px(16), round(tall * (last - first))))

    def draw_wave(self):
        """Loudness as bars. Without a clip it is a dotted line."""
        x1, middle, x2 = self.wave_box
        self.page.delete("wave")
        step, thick = self.px(6), max(2, self.px(3))
        n = max(1, (x2 - x1) // step)
        tall = [thick / 2] * n
        if self.samples:
            part = max(1, len(self.samples) // n)
            loud = [max(map(abs, self.samples[i * part:(i + 1) * part]), default=0) for i in range(n)]
            top = max(loud) or 1
            tall = [max(thick / 2, v / top * self.px(34)) for v in loud]
        self.bars = [self.page.create_rectangle(x1 + i * step, middle - v, x1 + i * step + thick, middle + v,
                                                fill=BAR, width=0, tags="wave") for i, v in enumerate(tall)]
        self.lit = 0
        self.progress()

    def progress(self):
        length = len(self.samples) / sample_rate if self.samples else 0
        now = min(length, time.perf_counter() - self.started) if self.started else 0
        lit = round(now / length * len(self.bars)) if length else 0
        for i in range(min(lit, self.lit), max(lit, self.lit)):
            self.page.itemconfig(self.bars[i], fill=GREEN if i < lit else BAR)
        self.lit = lit
        self.page.itemconfig(self.clock, text=f"{now:.1f} / {length:.1f} s" if length else "")
        return self.started is not None and now >= length

    def say_status(self, message):
        self.message = message
        if hasattr(self, "status"):
            self.page.itemconfig(self.status, text=message)

    def show_count(self):
        n = len(self.words())
        self.page.itemconfig(self.count, text=f"{n} character{'' if n == 1 else 's'}")

    # ---- speaking

    def words(self):
        return self.text.get("1.0", "end-1c").strip()

    def edited(self, event):
        if self.text.edit_modified():
            self.text.edit_modified(False)
            if hasattr(self, "count"):
                self.show_count()

    def example(self, sentence):
        self.text.delete("1.0", "end")
        self.text.insert("1.0", sentence)
        self.stop()
        self.make(self.start)

    def toggle(self):
        if self.started is not None:
            self.stop()
        else:
            self.make(self.start)

    def make(self, then):
        """Render the text unless this clip is already there, then go on."""
        words = self.words()
        if self.busy:
            return
        if not words:
            self.say_status("Type something first.")
            self.text.focus_set()
        elif words == self.said:
            then()
        else:
            self.stop()
            self.busy, self.after_make = True, then
            self.play.enable(False)
            self.save.enable(False)
            self.say_status("Making the speech...")
            threading.Thread(target=self.work, args=(words,), daemon=True).start()
            self.root.after(20, self.wait)

    def work(self, words):
        try:
            self.done.put((words, say(words), None))
        except Exception as error:
            self.done.put((words, None, str(error)))

    def wait(self):
        try:
            words, samples, error = self.done.get_nowait()
        except Empty:
            self.root.after(20, self.wait)
            return
        self.busy = False
        self.play.enable(True)
        self.save.enable(True)
        if error is None:
            try:
                with wave.open(self.clip, "wb") as f:
                    f.setnchannels(1)
                    f.setsampwidth(2)
                    f.setframerate(sample_rate)
                    f.writeframes(samples.tobytes())
            except OSError as problem:
                error = str(problem)
        if error is not None:
            self.say_status(error)
            return
        self.samples, self.said = samples, words
        self.draw_wave()
        self.after_make()

    def start(self):
        try:
            winsound.PlaySound(self.clip, winsound.SND_FILENAME | winsound.SND_ASYNC | winsound.SND_NODEFAULT)
        except RuntimeError:
            self.say_status("Windows could not play the sound. You can still save it.")
            return
        self.started = time.perf_counter()
        self.play.playing = True
        self.play.draw()
        self.say_status("Speaking. Esc stops it.")
        self.timer = self.root.after(30, self.tick)

    def tick(self):
        if self.started is None:
            return
        if self.progress():
            self.stop()
        else:
            self.timer = self.root.after(30, self.tick)

    def stop(self):
        if self.started is None:
            return
        winsound.PlaySound(None, 0)
        self.root.after_cancel(self.timer)
        self.started = None
        self.play.playing = False
        self.play.draw()
        self.progress()
        self.say_status("Press play, or Ctrl+Enter.")

    def save_wav(self):
        self.make(self.save_clip)

    def save_clip(self):
        place = filedialog.asksaveasfilename(parent=self.root, defaultextension=".wav", initialfile="kanti.wav",
                                             filetypes=[("WAV audio", "*.wav")])
        if not place:
            return
        try:
            with open(self.clip, "rb") as source, open(place, "wb") as target:
                target.write(source.read())
            self.say_status(f"Saved {os.path.basename(place)}.")
        except OSError as error:
            self.say_status(f"Could not save: {error.strerror}.")

    def close(self):
        self.stop()
        self.root.destroy()
        self.folder.cleanup()


def main():
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(1)   # sharp text on high-resolution screens
    except (AttributeError, OSError):
        pass                                             # older Windows: the window is only less sharp
    root = tk.Tk()
    App(root)
    root.mainloop()


if __name__ == "__main__":
    main()
