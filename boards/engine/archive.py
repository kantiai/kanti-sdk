"""Create deterministic release zip files from staged SDKs."""
from pathlib import Path
import hashlib
import subprocess
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

root = Path(__file__).resolve().parents[1]
dist = root / "dist"
dist.mkdir(exist_ok=True)
packages = "arduino esp-idf platformio pico teensy stm32 zephyr micropython circuitpython esphome tinygo mbed nuttx riot"
for package in packages.split():
    if package == "arduino":
        folder = root / "arduino/KantiTTS"
    else:
        subprocess.run(["engine/package.sh", package], cwd=root, check=True)
        folder = dist / package
    name = "KantiTTS" if package == "arduino" else "kanti-tts-" + package
    dest = dist / (name + "-1.0.1.zip")
    if package == "arduino":
        paths = subprocess.check_output(["git", "ls-files", "-z", "."], cwd=folder)
        files = [folder / p for p in paths.decode().split("\0") if p]
    else:
        files = folder.rglob("*")
    with ZipFile(dest, "w") as archive:
        for path in sorted(files):
            if not path.is_file():
                continue
            if path.is_symlink() or path.name in ("secrets.yaml", ".env"):
                raise ValueError("Unexpected file " + str(path))
            item = ZipInfo(name + "/" + path.relative_to(folder).as_posix(), (2026,12,29,0,0,0))
            item.external_attr = (0o100755 if path.stat().st_mode & 0o111 else 0o100644) << 16
            archive.writestr(item, path.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(dest) as archive:
        if archive.testzip() is not None:
            raise ValueError("Damaged archive")
        for legal in ["LICENSE", "NOTICE", "CMUDICT-LICENSE"]:
            if archive.read(name + "/" + legal) != (root/legal).read_bytes():
                raise ValueError("Missing licence")
    print(dest.name, dest.stat().st_size, hashlib.sha256(dest.read_bytes()).hexdigest())
