"""The real pygame with its silent sound driver: 50 lines, one line to its end, stop, blank text."""
import os
import sys
import time
from pathlib import Path

os.environ.update(SDL_AUDIODRIVER="dummy", SDL_VIDEODRIVER="dummy")
import pygame
from kanti_pygame import KantiSay, TextError, say, stream

here = Path(__file__).resolve().parent
data = here if (here / "sentences.txt").exists() else here.parent.parent / "test"
lines = (data / "sentences.txt").read_text(encoding="utf-8").splitlines()
rows = (data / "expected.txt").read_text().splitlines()


def checksum(pcm):
    h = 2166136261
    for b in pcm:
        h = (h ^ b) * 16777619 & 0xffffffff
    return h


count = 0
for i, text in enumerate(lines):
    pcm = say(text).result()
    assert rows[i] == f"{i+1} {len(pcm)//2} {checksum(pcm)}", text
    if i == 0:
        blocks = []
        stream(text, blocks.append).result()
        assert b"".join(blocks) == pcm
    count += 1
assert count == 50

pygame.init()
pygame.display.set_mode((64, 64))
heard = []
npc = KantiSay(heard.append)
npc.speak("Welcome home.")
start, played = time.monotonic(), False
while npc.speaking and time.monotonic() - start < 12:
    npc.update()
    played |= pygame.mixer.get_busy()
    pygame.time.wait(4)
assert played and not npc.speaking and max(heard) > .3 and heard[-1] == 0, (played, heard[-3:])

npc.speak("This line is cut short.").result()
npc.update()
assert npc.speaking and pygame.mixer.get_busy()
npc.stop()
assert not npc.speaking and not pygame.mixer.get_busy() and npc.loudness == 0

for bad in ("", "  ", "a\0b", None):
    try:
        npc.speak(bad)
    except TextError:
        continue
    raise AssertionError(bad)
print(f"pygame {pygame.version.ver}, Python {sys.version.split()[0]}: 50/50, a line to its end, mouth peak {max(heard):.2f}, stop, blank")
pygame.quit()
