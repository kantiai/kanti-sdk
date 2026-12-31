"""The app's icon in every size Windows asks for, from one picture."""
import pathlib

from PIL import Image

top = pathlib.Path(__file__).resolve().parent.parent
icon = Image.open(top / "package/icon.png").convert("RGBA")
out = top / "package/Assets"
out.mkdir(exist_ok=True)


def make(name, w, h, share):
    side = round(min(w, h) * share)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.alpha_composite(icon.resize((side, side), Image.LANCZOS), ((w - side) // 2, (h - side) // 2))
    canvas.save(out / name)


for scale in (100, 200, 400):
    make(f"StoreLogo.scale-{scale}.png", 50 * scale // 100, 50 * scale // 100, 1)
    make(f"Square150.scale-{scale}.png", 150 * scale // 100, 150 * scale // 100, .6)
    make(f"Square44.scale-{scale}.png", 44 * scale // 100, 44 * scale // 100, 1)
    make(f"Wide310.scale-{scale}.png", 310 * scale // 100, 150 * scale // 100, .6)
for side in (16, 24, 32, 48, 256):
    make(f"Square44.targetsize-{side}.png", side, side, 1)
    make(f"Square44.targetsize-{side}_altform-unplated.png", side, side, 1)
icon.save(top / "src/reader.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (256, 256)])
