"""Pack the SDK runtime, fonts, licences and C example into one local file."""
import argparse
import base64
import hashlib
import html
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def read(path):
    return path.read_text(encoding="utf-8")


def checked(name, digest):
    path = ROOT / name
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected SDK input: {name}")
    return read(path)


def pack():
    core = checked("npm/core.js", "9803de007ed3015892953356742af4c1488acb5095eadd032cc19c3fddef203a")
    voice = checked("npm/voice.js", "905b4728d1b35b6ed5d675ff4f9b1ab21c5cf27a7bf1236b28f747c9e04bc7c6")
    index = checked("npm/index.js", "e7ccf03e9e0bdea8887ea6f6fce7f95bd16567241485df0f30bc3984cdf27024")
    runtime = json.loads(voice.split("export default ", 1)[1])
    tail = index.split("export const workerSource = source + ", 1)[1].split("let workerURL", 1)[0]
    lines = read(ROOT / "test/sentences.txt").splitlines()[:3]
    rows = [list(map(int, s.split())) for s in read(ROOT / "test/expected.txt").splitlines()[:3]]
    if rows != [[1, 74112, 1297264276], [2, 69504, 306031322], [3, 91776, 737569563]]:
        raise ValueError("Wrong reference rows")
    native = read(HERE / "run.c")
    if not all(json.dumps(line) in native for line in lines):
        raise ValueError("Check the native inputs")
    code = "\n".join([runtime, core.replace("export ", ""), "const workerTail = " + tail,
                      "const lines = " + json.dumps(lines), "const rows = " + json.dumps(rows),
                      read(HERE / "race.js")])
    if "</script" in code.lower():
        raise ValueError("Unexpected script delimiter")
    page = read(HERE / "page.html")
    fonts = HERE / "fonts"
    for f in sorted(fonts.glob("*.woff2")):
        url = "data:font/woff2;base64," + base64.b64encode(f.read_bytes()).decode()
        page = page.replace("fonts/" + f.name, url)
    terms = [ROOT / name for name in ("NOTICE", "LICENSE", "CMUDICT-LICENSE")]
    terms += sorted(fonts.glob("OFL*.txt"))
    credits = "\n".join(read(f) for f in terms)
    return (page.replace("<!--SOURCE-->", html.escape(native))
            .replace("<!--TERMS-->", html.escape(credits))
            .replace("/*SCRIPT*/", code)).encode()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, nargs="?", default=HERE / "build/sprint.html")
    parser.add_argument("--maxWorkers", type=int, choices=[1], default=1)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    data = pack()
    args.output.write_bytes(data)
    print(hashlib.sha256(data).hexdigest(), args.output.name, len(data), "bytes")
