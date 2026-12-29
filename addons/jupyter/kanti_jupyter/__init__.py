"""Kanti Tiny Jupyter / IPython extension: %%say magic and long-cell notifications."""
import base64
import ctypes
import os
import platform
import shlex
import shutil
import subprocess
import tempfile
import threading
import time

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiError(RuntimeError):
    pass


class KantiEmptyTextError(KantiError, ValueError):
    pass


class KantiSynthesisError(KantiError):
    pass


_PCM_CB = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.POINTER(ctypes.c_int16), ctypes.c_int, ctypes.c_void_p)


def _platform_tag():
    sys_name = platform.system()
    mach = platform.machine().lower()
    if sys_name == "Darwin":
        arch = "arm64" if mach in ("arm64", "aarch64") else "x86_64"
        return f"darwin-{arch}", "libkanti.dylib"
    if sys_name == "Windows":
        return "windows-x86_64", "kanti.dll"
    arch = "aarch64" if mach in ("arm64", "aarch64") else "x86_64"
    return f"linux-{arch}", "libkanti.so"


def _find_library(explicit_path=None):
    if explicit_path and os.path.isfile(explicit_path):
        return explicit_path
    env_path = os.environ.get("KANTI_LIB_PATH")
    if env_path and os.path.isfile(env_path):
        return env_path
    tag, lib_name = _platform_tag()
    here = os.path.dirname(os.path.abspath(__file__))
    for path in (
        os.path.join(here, "native", tag, lib_name),
        os.path.join(here, "native", lib_name),
        os.path.join(here, lib_name),
        os.path.join(here, "..", "..", "core", "native", "build", "cross", tag, lib_name),
        os.path.join(here, "..", "..", "core", "native", "build", lib_name),
    ):
        if os.path.isfile(path):
            return path
    raise KantiError(f"Could not locate {tag}/{lib_name}; build core/native or set KANTI_LIB_PATH.")


class KantiJupyterEngine:
    sample_rate = SAMPLE_RATE
    default_seed = DEFAULT_SEED

    def __init__(self, lib_path=None):
        self._lib = ctypes.CDLL(_find_library(lib_path))
        self._lib.kanti_init.argtypes = []
        self._lib.kanti_init.restype = None
        self._lib.kanti_say_pcm.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_int16))]
        self._lib.kanti_say_pcm.restype = ctypes.c_int
        self._lib.kanti_say_wav.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_uint8))]
        self._lib.kanti_say_wav.restype = ctypes.c_int
        self._lib.kanti_stream.argtypes = [ctypes.c_char_p, ctypes.c_uint32, _PCM_CB, ctypes.c_void_p]
        self._lib.kanti_stream.restype = ctypes.c_int
        self._lib.kanti_free.argtypes = [ctypes.c_void_p]
        self._lib.kanti_free.restype = None
        self._lock = threading.Lock()
        self._lib.kanti_init()

    def _validate(self, text):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        return text.encode("utf-8")

    def say(self, text, seed=DEFAULT_SEED):
        raw = self._validate(text)
        ptr = ctypes.POINTER(ctypes.c_int16)()
        with self._lock:
            n = self._lib.kanti_say_pcm(raw, ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise KantiSynthesisError(f"Synthesis failed ({n})")
            try:
                return [ptr[i] for i in range(n)]
            finally:
                self._lib.kanti_free(ptr)

    def say_wav(self, text, seed=DEFAULT_SEED):
        raw = self._validate(text)
        ptr = ctypes.POINTER(ctypes.c_uint8)()
        with self._lock:
            n = self._lib.kanti_say_wav(raw, ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise KantiSynthesisError(f"WAV synthesis failed ({n})")
            try:
                return ctypes.string_at(ptr, n)
            finally:
                self._lib.kanti_free(ptr)

    def stream(self, text, on_samples, seed=DEFAULT_SEED):
        raw = self._validate(text)
        @_PCM_CB
        def _cb(pcm_ptr, count, _u):
            res = on_samples([pcm_ptr[i] for i in range(count)])
            return 1 if res is False else 0
        with self._lock:
            rc = self._lib.kanti_stream(raw, ctypes.c_uint32(seed), _cb, None)
            if rc == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if rc < 0:
                raise KantiSynthesisError(f"Stream failed ({rc})")
            return rc

    def wav_to_html(self, wav_bytes, autoplay=True):
        b64 = base64.b64encode(wav_bytes).decode("ascii")
        ap = " autoplay" if autoplay else ""
        return f'<audio controls{ap} src="data:audio/wav;base64,{b64}"></audio>'

    def speak_local_async(self, text, seed=DEFAULT_SEED):
        wav = self.say_wav(text, seed=seed)
        def _play():
            fd, path = tempfile.mkstemp(prefix="kanti-nb-", suffix=".wav")
            try:
                with os.fdopen(fd, "wb") as f:
                    f.write(wav)
                if platform.system() == "Darwin":
                    cmd = ["afplay", path]
                elif platform.system() == "Windows":
                    esc = path.replace("'", "''")
                    cmd = ["powershell", "-NoProfile", "-Command", f"(New-Object System.Media.SoundPlayer '{esc}').PlaySync()"]
                else:
                    cmd = next((c for c in (["paplay", path], ["aplay", "-q", path], ["pw-play", path]) if shutil.which(c[0])), None)
                if cmd:
                    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            finally:
                try:
                    os.unlink(path)
                except OSError:
                    pass
        t = threading.Thread(target=_play, daemon=True)
        t.start()
        return t


def format_cell_announcement(elapsed_seconds, error=None, custom_message=None):
    secs = max(1, round(elapsed_seconds))
    unit = "second" if secs == 1 else "seconds"
    if error is not None:
        err_name = type(error).__name__
        return f"Cell failed with {err_name} after {secs} {unit}."
    if custom_message:
        return custom_message
    return f"Cell finished in {secs} {unit}."


class KantiCellNotifier:
    """Announces when a Jupyter cell exceeds min_seconds or when armed for the next cell."""

    def __init__(self, engine, min_seconds=10.0, display_fn=None):
        self.engine = engine
        self.min_seconds = float(min_seconds)
        self.enabled = False
        self.once_message = None
        self._skip_current_cell = False
        self._start = None
        self._display_fn = display_fn

    def pre_run_cell(self, _info=None):
        self._start = time.monotonic()

    def post_run_cell(self, result=None):
        if self._start is None:
            return None
        elapsed = time.monotonic() - self._start
        self._start = None
        if self._skip_current_cell:
            self._skip_current_cell = False
            return None
        should_announce = self.once_message is not None or (self.enabled and elapsed >= self.min_seconds)
        msg_override = self.once_message
        self.once_message = None
        if not should_announce:
            return None
        err = getattr(result, "error_in_exec", None) or getattr(result, "error_before_exec", None)
        spoken = format_cell_announcement(elapsed, error=err, custom_message=msg_override)
        wav = self.engine.say_wav(spoken)
        if self._display_fn:
            self._display_fn(self.engine.wav_to_html(wav, autoplay=True))
        return spoken, wav


def parse_say_args(line):
    tokens = shlex.split(line or "")
    seed = DEFAULT_SEED
    save_path = None
    autoplay = True
    local = False
    text_parts = []
    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if tok == "--seed" and i + 1 < len(tokens):
            seed = int(tokens[i + 1], 0)
            i += 2
        elif tok in ("-o", "--save") and i + 1 < len(tokens):
            save_path = tokens[i + 1]
            i += 2
        elif tok == "--no-autoplay":
            autoplay = False
            i += 1
        elif tok == "--local":
            local = True
            i += 1
        else:
            text_parts.append(tok)
            i += 1
    return {"seed": seed, "save": save_path, "autoplay": autoplay, "local": local, "text": " ".join(text_parts)}


def load_ipython_extension(ipython):
    from IPython.display import HTML, display

    engine = KantiJupyterEngine()
    notifier = KantiCellNotifier(engine, min_seconds=10.0, display_fn=lambda html: display(HTML(html)))

    def say_magic(line, cell=None):
        opts = parse_say_args(line)
        text = cell if cell is not None else opts["text"]
        wav = engine.say_wav(text, seed=opts["seed"])
        if opts["save"]:
            with open(opts["save"], "wb") as f:
                f.write(wav)
        if opts["local"]:
            engine.speak_local_async(text, seed=opts["seed"])
        return HTML(engine.wav_to_html(wav, autoplay=opts["autoplay"]))

    def notify_magic(line):
        arg = (line or "").strip()
        if arg == "off":
            notifier.enabled = False
            notifier.once_message = None
            return "Kanti cell notifications disabled."
        if arg == "once" or arg.startswith("once "):
            notifier.once_message = arg[4:].strip() or "Your cell is done."
            notifier._skip_current_cell = True
            return "Kanti will speak when the next cell finishes."
        if arg:
            notifier.min_seconds = float(arg)
        notifier.enabled = True
        notifier._skip_current_cell = True
        return f"Kanti will announce cells taking at least {notifier.min_seconds:g} seconds."

    ipython.register_magic_function(say_magic, magic_kind="line_cell", magic_name="say")
    ipython.register_magic_function(notify_magic, magic_kind="line", magic_name="kanti_notify")
    ipython.events.register("pre_run_cell", notifier.pre_run_cell)
    ipython.events.register("post_run_cell", notifier.post_run_cell)
