"""Makes the zip for `haxelib submit`. Usage: python3 haxe/pack.py OUT.zip, in the games folder."""
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

root = Path(__file__).resolve().parent
sys.path.insert(0, str(root.parent / "web"))
files = {}
for path in ["haxelib.json", "extraParams.hxml", "README.md", "LICENSE", "NOTICE", "CMUDICT-LICENSE"]:
    files[path] = (root / path).read_bytes()
for path in sorted((root / "src").rglob("*.hx")):
    files[path.relative_to(root).as_posix()] = path.read_bytes()
if (root / "engine").exists():  # the repository of its own
    for path in sorted((root / "engine").iterdir()):
        files["engine/" + path.name] = path.read_bytes()
    files["src/kanti/kanti-web.js"] = (root / "src/kanti/kanti-web.js").read_bytes()
else:  # kanti-sdk
    from bundle import bundle
    for name in "g2p.c g2p.h g2p_ctx.h g2p_ctx_data.h g2p_norm.h g2p_words.h g2p_words_data.h kt.c kt.h kt_fast.inc kt_math.inc kt_p4.inc kt_simd.inc kt_weights.h".split():
        files["engine/" + name] = (root.parent / "engine" / name).read_bytes()
    files["engine/voice.c"] = (root.parent / "native/voice.c").read_bytes()
    files["src/kanti/kanti-web.js"] = bundle().encode()
with ZipFile(sys.argv[1], "w", ZIP_DEFLATED) as z:
    for name, data in sorted(files.items()):
        z.writestr(ZipInfo(name, (2026, 12, 31, 0, 0, 0)), data, compress_type=ZIP_DEFLATED, compresslevel=9)
print(sys.argv[1], Path(sys.argv[1]).stat().st_size)
