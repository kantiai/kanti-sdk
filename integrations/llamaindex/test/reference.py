"""50 reference sentences, compared sample for sample."""

from pathlib import Path

HERE = Path(__file__).resolve().parent
SENTENCES = (HERE / "sentences.txt").read_text(encoding="utf-8").splitlines()
EXPECTED = (HERE / "expected.txt").read_text().splitlines()
assert len(SENTENCES) == len(EXPECTED) == 50


def line(number: int, pcm: bytes) -> str:
    """The line of expected.txt that this audio belongs to."""
    checksum = 2166136261
    for byte in pcm:
        checksum = ((checksum ^ byte) * 16777619) & 0xFFFFFFFF
    return f"{number} {len(pcm) // 2} {checksum}"
