#!/usr/bin/env python3
"""Make the folder of an add-on's own repository from this one.

  export.py ADDON DEST [--engine] [--libs FILE_KIND=FOLDER/IN/DEST ...] [--natives DIR] [--extra FROM=TO ...]

Copies addons/ADDON with the licence files and the 50 test sentences. --engine adds the C sources.
--libs lib=native and --libs cli=bin copy what core/native/build-cross.sh made for each system.
"""
import argparse
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIND = {
    "lib": {"darwin-arm64": "libkanti.dylib", "darwin-x86_64": "libkanti.dylib", "linux-x86_64": "libkanti.so",
            "linux-aarch64": "libkanti.so", "windows-x86_64": "kanti.dll"},
    "cli": {"darwin-arm64": "kanti-tts", "darwin-x86_64": "kanti-tts", "linux-x86_64": "kanti-tts",
            "linux-aarch64": "kanti-tts", "windows-x86_64": "kanti-tts.exe"},
}


def main():
    p = argparse.ArgumentParser()
    p.add_argument("addon")
    p.add_argument("dest")
    p.add_argument("--engine", action="store_true")
    p.add_argument("--libs", action="append", default=[])
    p.add_argument("--extra", action="append", default=[], help="FROM=TO, from the top of kanti-sdk")
    p.add_argument("--natives", default=os.environ.get("KANTI_CROSS_OUT", os.path.join(ROOT, "core/native/build/cross")))
    p.add_argument("--only", default="", help="darwin, linux or windows: leave the other systems out")
    a = p.parse_args()
    src = a.addon if os.path.isdir(a.addon) else os.path.join(ROOT, a.addon)
    os.makedirs(a.dest, exist_ok=True)
    for name in os.listdir(a.dest):
        if name != ".git":
            q = os.path.join(a.dest, name)
            shutil.rmtree(q) if os.path.isdir(q) and not os.path.islink(q) else os.remove(q)
    shutil.copytree(src, a.dest, dirs_exist_ok=True, symlinks=True,
                    ignore=shutil.ignore_patterns("build", "dist", "node_modules", "__pycache__", ".gradle", "*.wav"))
    for f in ("LICENSE", "NOTICE", "CMUDICT-LICENSE"):
        there = os.path.join(a.dest, f)  # Blender add-ons are GPL, only the voice is Apache-2.0.
        own = os.path.exists(there) and open(there, "rb").read() != open(os.path.join(ROOT, f), "rb").read()
        shutil.copy2(os.path.join(ROOT, f), os.path.join(a.dest, f + "-VOICE" if own else f))
    os.makedirs(os.path.join(a.dest, "test"), exist_ok=True)
    for f in ("sentences.txt", "expected.txt"):
        shutil.copy2(os.path.join(ROOT, "test", f), os.path.join(a.dest, "test"))
    if a.engine:
        shutil.copytree(os.path.join(ROOT, "engine"), os.path.join(a.dest, "engine"), ignore=shutil.ignore_patterns("sync.sh"))
        os.makedirs(os.path.join(a.dest, "native"), exist_ok=True)
        for f in ("kanti_lib.c", "kanti_lib.h", "kanti_cli.c"):
            shutil.copy2(os.path.join(ROOT, "core/native", f), os.path.join(a.dest, "native"))
        shutil.copytree(os.path.join(ROOT, "core/native/jni_win"), os.path.join(a.dest, "native/jni_win"), dirs_exist_ok=True)
    for spec in a.extra:
        src, where = spec.split("=")
        src, where = os.path.join(ROOT, "..", src), os.path.join(a.dest, where)
        if os.path.isdir(src):
            shutil.copytree(src, where, dirs_exist_ok=True, ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "dist", ".stage"))
        else:
            os.makedirs(os.path.dirname(where), exist_ok=True)
            shutil.copy2(src, where)
    for spec in a.libs:
        kind, where = spec.split("=")
        for plat, name in KIND[kind].items():
            if not plat.startswith(a.only):
                continue
            d = os.path.join(a.dest, where, plat)
            os.makedirs(d, exist_ok=True)
            shutil.copy2(os.path.join(a.natives, plat, name), d)
    print("wrote", a.dest)


if __name__ == "__main__":
    main()
