"""Writes page.h from page.html: python3 embed.py"""
from pathlib import Path

here = Path(__file__).parent
page = (here / "page.html").read_bytes()
rows = [",".join(map(str, page[i:i + 32])) for i in range(0, len(page), 32)]
(here / "page.h").write_text(
    "/* Made from page.html by embed.py. */\nstatic const unsigned char PAGE[] = {\n" + ",\n".join(rows) + "\n};\n"
)
