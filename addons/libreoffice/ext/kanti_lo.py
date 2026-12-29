"""Kanti Tiny LibreOffice UNO Python extension."""
import ctypes
import os
import platform
import shutil
import subprocess
import tempfile
import threading

SAMPLE_RATE = 24000
DEFAULT_SEED = 0x5EED1234


class KantiEmptyTextError(ValueError):
    pass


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


def find_library(explicit_path=None):
    if explicit_path and os.path.isfile(explicit_path):
        return explicit_path
    env_path = os.environ.get("KANTI_LIB_PATH")
    if env_path and os.path.isfile(env_path):
        return env_path
    tag, name = _platform_tag()
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (
        os.path.join(here, "native", tag, name),
        os.path.join(here, "native", name),
        os.path.join(here, name),
        os.path.join(here, "..", "..", "core", "native", "build", "cross", tag, name),
        os.path.join(here, "..", "..", "core", "native", "build", name),
    ):
        if os.path.isfile(cand):
            return cand
    raise RuntimeError(f"Could not locate {tag}/{name}")


class KantiLibreOfficeEngine:
    sample_rate = SAMPLE_RATE
    default_seed = DEFAULT_SEED

    def __init__(self, lib_path=None):
        self._lib = ctypes.CDLL(find_library(lib_path))
        self._lib.kanti_init.argtypes = []
        self._lib.kanti_say_pcm.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.POINTER(ctypes.c_int16))]
        self._lib.kanti_say_pcm.restype = ctypes.c_int
        self._lib.kanti_say_wav_file.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.c_char_p]
        self._lib.kanti_say_wav_file.restype = ctypes.c_int
        self._lib.kanti_free.argtypes = [ctypes.c_void_p]
        self._lock = threading.Lock()
        self._proc_lock = threading.Lock()
        self._proc = None
        self._epoch = 0
        self._lib.kanti_init()

    def say(self, text, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        ptr = ctypes.POINTER(ctypes.c_int16)()
        with self._lock:
            n = self._lib.kanti_say_pcm(text.encode("utf-8"), ctypes.c_uint32(seed), ctypes.byref(ptr))
            if n == -2:
                raise KantiEmptyTextError("Text to speak must not be empty.")
            if n <= 0 or not ptr:
                raise RuntimeError(f"Synthesis failed ({n})")
            try:
                return [ptr[i] for i in range(n)]
            finally:
                self._lib.kanti_free(ptr)

    def speak_async(self, text, seed=DEFAULT_SEED):
        if not isinstance(text, str) or not text.strip():
            raise KantiEmptyTextError("Text to speak must not be empty.")
        self.stop()
        with self._proc_lock:
            self._epoch += 1
            my_epoch = self._epoch

        def _job():
            fd, path = tempfile.mkstemp(prefix="kanti-lo-", suffix=".wav")
            os.close(fd)
            proc = None
            try:
                with self._lock:
                    rc = self._lib.kanti_say_wav_file(text.encode("utf-8"), ctypes.c_uint32(seed), path.encode("utf-8"))
                if rc <= 0:
                    return
                with self._proc_lock:
                    if my_epoch != self._epoch:
                        return
                esc = path.replace("'", "''")
                cmd = (
                    ["afplay", path] if platform.system() == "Darwin"
                    else (["powershell", "-NoProfile", "-NonInteractive", "-Command", f"(New-Object System.Media.SoundPlayer '{esc}').PlaySync()"]
                          if platform.system() == "Windows"
                          else next((c for c in (["paplay", path], ["aplay", "-q", path], ["pw-play", path], ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", path]) if shutil.which(c[0])), None))
                )
                if cmd:
                    with self._proc_lock:
                        if my_epoch != self._epoch:
                            return
                        proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                        self._proc = proc
                    proc.wait()
            finally:
                with self._proc_lock:
                    if self._proc is proc:
                        self._proc = None
                try:
                    os.unlink(path)
                except OSError:
                    pass
        t = threading.Thread(target=_job, daemon=True)
        t.start()
        return t

    def stop(self):
        with self._proc_lock:
            self._epoch += 1
            if self._proc and self._proc.poll() is None:
                try:
                    self._proc.terminate()
                except OSError:
                    pass


try:
    import unohelper
    from com.sun.star.task import XJobExecutor

    _ENGINE = None

    class KantiTinyJob(unohelper.Base, XJobExecutor):
        def __init__(self, ctx):
            self.ctx = ctx

        def trigger(self, args):
            global _ENGINE
            if _ENGINE is None:
                _ENGINE = KantiLibreOfficeEngine()
            if args == "stop":
                _ENGINE.stop()
                return
            desktop = self.ctx.ServiceManager.createInstanceWithContext("com.sun.star.frame.Desktop", self.ctx)
            doc = desktop.getCurrentComponent()
            if not doc:
                return
            sel = doc.getCurrentSelection()
            text = ""
            if hasattr(sel, "getByIndex") and sel.getCount() > 0:
                text = sel.getByIndex(0).getString()
            elif hasattr(sel, "getString"):
                text = sel.getString()
            if text and text.strip():
                _ENGINE.speak_async(text)

    g_ImplementationHelper = unohelper.ImplementationHelper()
    g_ImplementationHelper.addImplementation(
        KantiTinyJob,
        "com.kantiai.KantiTinyJob",
        ("com.kantiai.KantiTinyJob", "com.sun.star.task.JobExecutor"),
    )
except ImportError:
    pass
