"""Small PEP 517 backend. No Python headers or build dependencies are needed."""
import base64
import csv
import hashlib
import io
import os
from pathlib import Path
import platform
import re
import shlex
import subprocess
import sys
import sysconfig
import tarfile
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE if (HERE / "engine").is_dir() else HERE.parent
VERSION = re.search(r'^version = "([^"]+)"', (HERE / "pyproject.toml").read_text(), re.M)[1]
NAME = "kanti_tts-" + VERSION
INFO = NAME + ".dist-info/"
LICENSES = ("LICENSE", "NOTICE", "CMUDICT-LICENSE")
# Only the ctypes library is platform specific. There is no CPython ABI.
TARGETS = {
    "macosx_11_0_arm64": "aarch64-macos.11.0",
    "macosx_10_15_x86_64": "x86_64-macos.10.15",
    "manylinux_2_17_x86_64": "x86_64-linux-gnu.2.17",
    "manylinux_2_17_aarch64": "aarch64-linux-gnu.2.17",
    "musllinux_1_2_x86_64": "x86_64-linux-musl",
    "musllinux_1_2_aarch64": "aarch64-linux-musl",
    "win_amd64": "x86_64-windows-gnu",
}


def metadata():
    return (f"""Metadata-Version: 2.4
Name: kanti-tts
Version: {VERSION}
Summary: Text to speech in 251 KB. Kanti Tiny speaks English offline.
Author: Kanti AI
Keywords: tts,text-to-speech,speech,voice,offline,embedded,kanti
Project-URL: Homepage, https://kantiai.com
Project-URL: Source, https://github.com/kantiai/kanti-sdk
Project-URL: Issues, https://github.com/kantiai/kanti-sdk/issues
Classifier: Programming Language :: Python :: 3
Classifier: Operating System :: MacOS
Classifier: Operating System :: POSIX :: Linux
Classifier: Operating System :: Microsoft :: Windows
Classifier: Topic :: Multimedia :: Sound/Audio :: Speech
Requires-Python: >=3.9
License-Expression: Apache-2.0
License-File: LICENSE
License-File: NOTICE
License-File: CMUDICT-LICENSE
Provides-Extra: numpy
Requires-Dist: numpy; extra == "numpy"
Description-Content-Type: text/markdown

""" + (HERE / "README.md").read_text(encoding="utf8")).encode()


def check_sources():
    for line in (ROOT / "SHA256SUMS").read_text().splitlines():
        digest, path = line.split("  ")
        if hashlib.sha256((ROOT / path).read_bytes()).hexdigest() != digest:
            raise ValueError(f"Source checksum mismatch for {path}")


def build_sdist(sdist_directory, config_settings=None):
    check_sources()
    dest = Path(sdist_directory, NAME + ".tar.gz")
    paths = ["SHA256SUMS", "bridge/voice.c", "bridge/bare/string.c", "bridge/bare/string.h", "bridge/bare/sys/auxv.h"]
    paths += [line.split("  ")[1] for line in (ROOT / "SHA256SUMS").read_text().splitlines()]
    with tarfile.open(dest, "w:gz", format=tarfile.PAX_FORMAT) as archive:
        for path in paths:
            archive.add(ROOT / path, NAME + "/" + path)
        for path in ["pyproject.toml", "backend.py", "README.md", "example/read.py",
                     "kanti_tts/__init__.py", "kanti_tts/__main__.py", "test/proof.py"]:
            archive.add(HERE / path, NAME + "/" + path)
        pkg = tarfile.TarInfo(NAME + "/PKG-INFO")
        pkg.size = len(metadata())
        archive.addfile(pkg, io.BytesIO(metadata()))
    return dest.name


def native_tag():
    if sys.platform == "darwin":
        return "macosx_11_0_arm64" if platform.machine() == "arm64" else "macosx_10_15_x86_64"
    return sysconfig.get_platform().replace("-", "_").replace(".", "_")


def compile_library(tmp, tag, cross):
    mac = tag.startswith("macosx")
    windows = tag.startswith("win")
    dst = Path(tmp, "voice" + (".dylib" if mac else ".dll" if windows else ".so"))
    if cross or windows:
        cmd = ["zig", "cc", "-target", TARGETS[tag], "-s"]
    else:
        cmd = shlex.split(os.environ.get("CC", "cc"))
    cmd += ["-std=c99", "-O3", "-fno-fast-math", "-ffp-contract=off", "-Iengine",
            '-DKT_WEIGHTS="kt_weights.h"', "engine/kt.c", "engine/g2p.c", "bridge/voice.c"]
    if mac:
        cmd += ["-dynamiclib", "-Wl,-install_name,@rpath/voice.dylib"]
        if not cross:
            cmd += ["-arch", platform.machine(), "-mmacosx-version-min=" + ("11.0" if tag.endswith("arm64") else "10.15")]
    else:
        cmd += ["-shared"]
    if not windows:
        cmd += ["-fPIC", "-fvisibility=hidden"]
    if "linux" in tag and cross:
        # No dynamic symbols from glibc, musl or a compiler runtime, but a weak getauxval on 64-bit ARM.
        cmd += ["-nostdlib", "-ffreestanding", "-Ibridge/bare", "bridge/bare/string.c",
                "-Wl,--no-undefined"]
    subprocess.run(cmd + ["-o", str(dst)], cwd=ROOT, check=True)
    return dst


def make_wheel(directory, tag, cross):
    check_sources()
    wheel_tag = "py3-none-" + tag
    dest = Path(directory, NAME + "-" + wheel_tag + ".whl")
    records = io.StringIO()
    writer = csv.writer(records, lineterminator="\n")
    with tempfile.TemporaryDirectory() as tmp:
        lib = compile_library(tmp, tag, cross)
        with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as whl:
            def add(path, data):
                whl.writestr(path, data)
                digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=")
                writer.writerow([path, "sha256=" + digest.decode(), len(data)])
            for path in ("__init__.py", "__main__.py"):
                add("kanti_tts/" + path, (HERE / "kanti_tts" / path).read_bytes())
            add("kanti_tts/" + lib.name, lib.read_bytes())
            add(INFO + "METADATA", metadata())
            add(INFO + "WHEEL", ("Wheel-Version: 1.0\nGenerator: kanti-tts\nRoot-Is-Purelib: false\nTag: " + wheel_tag + "\n").encode())
            add(INFO + "entry_points.txt", b"[console_scripts]\nkanti-tts = kanti_tts.__main__:main\n")
            for name in LICENSES:
                add(INFO + "licenses/" + name, (ROOT / name).read_bytes())
            writer.writerow([INFO + "RECORD", "", ""])
            whl.writestr(INFO + "RECORD", records.getvalue())
    return dest.name


def build_wheel(wheel_directory, config_settings=None, metadata_directory=None):
    return make_wheel(wheel_directory, native_tag(), False)


if __name__ == "__main__":
    out = HERE / "dist"
    out.mkdir(exist_ok=True)
    print(build_sdist(out), flush=True)
    for tag in sys.argv[1:] or TARGETS:
        print("Building", tag, flush=True)
        print(make_wheel(out, tag, True), flush=True)
