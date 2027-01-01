"""Inspect release artifacts with LLVM tools. Run on the build host."""
import base64
import csv
import hashlib
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import backend as b

out = b.HERE / "dist"
assert len(list(out.glob("*.whl"))) == len(b.TARGETS)
with tarfile.open(out / (b.NAME + ".tar.gz")) as src:
    for line in (b.ROOT / "SHA256SUMS").read_text().splitlines():
        sha, name = line.split("  ")
        assert hashlib.sha256(src.extractfile(b.NAME + "/" + name).read()).hexdigest() == sha
    print("sdist content verified")


def inspect(*args):
    return subprocess.check_output(args, text=True)


for tag, target in b.TARGETS.items():
    file = out / (b.NAME + "-py3-none-" + tag + ".whl")
    with zipfile.ZipFile(file) as z, tempfile.TemporaryDirectory() as tmp:
        assert ("Tag: py3-none-" + tag + "\n").encode() in z.read(b.INFO + "WHEEL")
        for name in b.LICENSES:
            assert z.read(b.INFO + "licenses/" + name) == (b.ROOT / name).read_bytes()
        paths = set()
        for path, digest, size in csv.reader(z.read(b.INFO + "RECORD").decode().splitlines()):
            paths.add(path)
            if path == b.INFO + "RECORD":
                continue
            data = z.read(path)
            assert len(data) == int(size)
            assert digest == "sha256=" + base64.urlsafe_b64encode(hashlib.sha256(data).digest()).decode().rstrip("=")
        assert paths == set(z.namelist())
        lib = z.extract(next(x for x in paths if x.startswith("kanti_tts/voice.")), tmp)
        desc = inspect("file", lib)
        if "linux" in tag:
            assert "ELF 64-bit" in desc and ("x86-64" if tag.endswith("x86_64") else "aarch64") in desc
            assert "NEEDED" not in inspect("llvm-readobj", "--dynamic-table", lib)
            assert not inspect("llvm-nm", "--dynamic", "--undefined-only", lib).strip()
            exports = inspect("llvm-nm", "--dynamic", "--defined-only", lib)
        elif "macosx" in tag:
            assert "Mach-O" in desc and tag.split("_", 3)[3] in desc
            versions = inspect("llvm-objdump", "--macho", "--private-headers", lib)
            assert ("11.0" if tag.endswith("arm64") else "10.15") in versions
            exports = inspect("llvm-nm", "-g", lib)
        else:
            assert "PE32+" in desc and "x86-64" in desc
            exports = inspect("llvm-readobj", "--coff-exports", lib)
            print([line.strip() for line in inspect("llvm-readobj", "--coff-imports", lib).splitlines() if "Name:" in line])
        for name in ("voice_init", "voice_render", "voice_speed"):
            assert name in exports
        print(tag, file.stat().st_size, "verified")
