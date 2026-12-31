"""Speaks the 50 reference sentences with the say command in a NuttX simulator build.

Use: nuttx_sim.py path/to/nuttx
"""
import os
import pty
import select
import subprocess
import sys
import tempfile
import time
import wave

here = os.path.dirname(os.path.abspath(__file__))
out = tempfile.mkdtemp(prefix="kanti-nuttx-")
sentences = open(here + "/sentences.txt").read().splitlines()
expected = [row.strip() for row in open(here + "/expected.txt")]
screen, port = pty.openpty()
nuttx = subprocess.Popen([os.path.abspath(sys.argv[1])], stdin=port, stdout=port, stderr=port)


def prompt():
    """Waits up to 15 seconds for the next NSH prompt."""
    seen = b""
    end = time.time() + 15
    while time.time() < end:
        if select.select([screen], [], [], 0.2)[0]:
            seen += os.read(screen, 65536)
            if b"nsh> " in seen:
                return
    sys.exit("NSH does not answer: " + seen.decode(errors="replace"))


def run(line):
    os.write(screen, line.encode() + b"\n")
    prompt()


prompt()
run(f"mount -t hostfs -o fs={out} /host")
match = 0
for i, text in enumerate(sentences, 1):
    run(f'say /host/{i}.wav "{text}"')
    with wave.open(f"{out}/{i}.wav") as sound:
        pcm = sound.readframes(sound.getnframes())
    total = 2166136261
    for byte in pcm:
        total = (total ^ byte) * 16777619 & 0xFFFFFFFF
    match += f"{i} {len(pcm) // 2} {total}" == expected[i - 1]
nuttx.terminate()
print(f"{match} of {len(sentences)} sentences match, sample for sample")
sys.exit(match != 50)
