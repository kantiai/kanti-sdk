"""Run against an installed wheel, or the installation from an sdist."""
from array import array
import asyncio
from concurrent.futures import ThreadPoolExecutor
import importlib.util
import io
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import wave

import kanti_tts as k

base = Path(__file__).resolve().parent
if not (base / "sentences.txt").exists():
    base = base.parents[1] / "test"
lines = (base / "sentences.txt").read_text(encoding="utf8").splitlines()
expected = (base / "expected.txt").read_text().splitlines()
speeds = [row.split() for row in (base / "speed.txt").read_text().splitlines()]
assert len(lines) == len(expected) == 50


def total(samples):
    checksum = 2166136261
    if sys.byteorder != "little":
        samples = samples[:]
        samples.byteswap()
    for byte in samples.tobytes():
        checksum = ((checksum ^ byte) * 16777619) & 0xffffffff
    return f"{len(samples)} {checksum}"


def check(i, samples):
    actual = f"{i + 1} {total(samples)}"
    assert actual == expected[i], (actual, expected[i])


for i, text in enumerate(lines):
    check(i, k.say(text))
print("50/50 reference lines", k.__file__, flush=True)


for line, speed, count, checksum in speeds:
    assert total(k.say(lines[int(line) - 1], speed=float(speed))) == f"{count} {checksum}", (line, speed)
assert len(speeds) == 50
assert k.say(lines[0], speed=9) == k.say(lines[0], speed=2)
assert k.say(lines[0], speed=0) == k.say(lines[0], speed=0.5)
check(0, k.say(lines[0], speed=1))
check(0, k.say(lines[0]))
print("50/50 lines at five speeds")


def rejects(exc, fn, *args, **options):
    try:
        fn(*args, **options)
    except exc:
        return
    raise AssertionError("Missing exception " + exc.__name__)


for text in [" ", "", None, "Hi\0hello"]:
    rejects(k.TextError, k.say, text)
rejects(ValueError, k.say, "Hi", -1)
for speed in ("fast", None, True, float("nan")):
    rejects(TypeError, k.say, "Hi", speed=speed)
rejects(k.KantiError, k.stream, "Hi", lambda x: k.say("Hi"))
rejects(ArithmeticError, k.stream, "Hi", lambda x: 1 / 0)
parts = []
k.stream(lines[0], parts.append)
assert len(parts) > 1
check(0, array("h", (s for part in parts for s in part)))
assert k.say(lines[0], 0) != k.say(lines[0])
assert len(k.say("Hello world. " * 120)) > 90 * len(k.say("Hello world."))
with ThreadPoolExecutor(max_workers=2) as pool:
    for i, result in enumerate(pool.map(k.say, lines[:3])):
        check(i, result)
check(0, asyncio.run(k.say_async(lines[0])))
data = io.BytesIO()
k.write_wav(data, lines[0])
data.seek(0)
with wave.open(data) as wav:
    assert (wav.getnchannels(), wav.getframerate(), wav.getsampwidth()) == (1, 24000, 2)
    check(0, array("h", wav.readframes(wav.getnframes())))
with tempfile.TemporaryDirectory() as folder:
    folder = Path(folder)
    good = folder / "good.wav"
    k.write_wav(good, lines[0])
    assert good.read_bytes() == data.getvalue()
    if os.name == "posix":
        good.chmod(0o640)
    kept = good.read_bytes()
    failing = [("", k.DEFAULT_SEED, k.TextError), ("   ", k.DEFAULT_SEED, k.TextError), ("Hi.", -1, ValueError)]
    for kind in (str, Path):
        for text, seed, error in failing:
            rejects(error, k.write_wav, kind(good), text, seed)
            assert good.read_bytes() == kept
            rejects(error, k.write_wav, kind(folder / "new.wav"), text, seed)
            assert os.listdir(folder) == ["good.wav"]
    # The disk fails in the middle of a save.
    real = wave.Wave_write.writeframesraw
    calls = []
    def full(self, block):
        calls.append(1)
        if len(calls) > 3:
            raise OSError("disk full")
        return real(self, block)
    wave.Wave_write.writeframesraw = full
    try:
        rejects(OSError, k.write_wav, good, lines[1])
    finally:
        wave.Wave_write.writeframesraw = real
    assert len(calls) > 3 and good.read_bytes() == kept and os.listdir(folder) == ["good.wav"]
    for text in ("", "   "):
        done = subprocess.run([sys.executable, "-m", k.__name__, text, str(good)], capture_output=True)
        assert done.returncode == 2 and good.read_bytes() == kept and os.listdir(folder) == ["good.wav"]
    if os.name == "posix":
        link = folder / "link.wav"
        link.symlink_to(good)
        k.write_wav(link, lines[1])
        assert link.is_symlink() and good.read_bytes() != kept and good.stat().st_mode & 0o777 == 0o640
        k.write_wav(os.devnull, lines[0])
    else:
        k.write_wav(good, lines[1])
        assert good.read_bytes() != kept
print("A failed save keeps the old file")
if importlib.util.find_spec("numpy"):
    samples = k.say(lines[0], numpy=True)
    assert str(samples.dtype) == "int16"
    check(0, samples)
    print("NumPy passed")
print("Validation, recovery, stream, seed, long text, serialization, async and WAV passed")
