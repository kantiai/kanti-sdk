"""Compare the packed Mac arm64 wheel and npm package to the frozen C CLI."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile

root = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1]).resolve()
subprocess.run(["shasum", "-a", "256", "-c", "SHA256SUMS"], cwd=source, check=True, stdout=subprocess.DEVNULL)
with tempfile.TemporaryDirectory() as scratch:
    path = Path(scratch)
    os.chdir(path)
    with zipfile.ZipFile(next((root / "python/dist").glob("*arm64.whl"))) as wheel:
        wheel.extractall(path)
    sys.path.insert(0, scratch)
    import kanti_tts as k
    with tarfile.open(root / "npm/kanti-tts-1.0.2.tgz") as archive:
        archive.extractall(path / "node_modules", filter="data")
    (path / "node_modules/package").rename(path / "node_modules/kanti-tts")
    Path("package.json").write_text('{"type":"module","dependencies":{"kanti-tts":"1.0.2"}}')
    Path("deno.json").write_text('{"nodeModulesDir":"manual"}')
    shutil.copy(root / "test/compare.mjs", path)
    shutil.copy(source / "test/sentences.txt", path)
    # Test the player handoff with an isolated WAV capture, never open audio.
    Path("afplay").write_text('#!/bin/sh\nexec /bin/cp "$1" player.wav\n')
    Path("afplay").chmod(0o755)
    os.environ["PATH"] = scratch + os.pathsep + os.environ["PATH"]
    subprocess.run(["cc", "-std=c99", "-O3", "-ffp-contract=off", "-fno-fast-math",
                    '-DKT_WEIGHTS="kt_weights.h"', "-I" + str(source / "engine"),
                    source / "kanti.c", source / "engine/kt.c", source / "engine/g2p.c",
                    "-o", path / "voice"], check=True)
    lines = Path("sentences.txt").read_text().splitlines()
    assert len(lines) == 50
    total = 0
    for i, text in enumerate(lines):
        file = Path(f"{i}.wav")
        subprocess.run(["./voice", text, file], check=True, stdout=subprocess.DEVNULL)
        audio = file.read_bytes()[44:]
        assert k.say(text).tobytes() == audio, i
        chunks = []
        k.stream(text, chunks.append)
        assert b"".join(chunk.tobytes() for chunk in chunks) == audio, i
        total += len(audio) // 2
    print("Python say and stream byte equality: 50/50 each,", total, "samples", flush=True)
    if sys.platform == "darwin":
        k.speak(lines[0])
        assert Path("player.wav").read_bytes() == Path("0.wav").read_bytes()
        print("Python player input matches", flush=True)
    for runtime in sys.argv[2:] or ["node"]:
        args = [runtime]
        if Path(runtime).name == "deno":
            args += ["run", "--cached-only", "--allow-read", "--allow-env", "--allow-write", "--allow-run=afplay"]
        print("Comparing", runtime, flush=True)
        subprocess.run([*args, "compare.mjs"], check=True)
