"""Asks the plugin as Flow does, and compares the 50 sentences sample for sample. Windows."""
import json
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
top = os.path.abspath(sys.argv[1])
sys.path.insert(0, top)
from kanti_voice import Voice


def ask(method, *parameters):
    r = subprocess.run([sys.executable, os.path.join(top, "main.py"), json.dumps({"method": method, "parameters": list(parameters)})], capture_output=True, text=True, timeout=30)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout) if r.stdout.strip() else None


assert ask("query", "Grüße, \"Ana\"")["result"][0]["Title"] == "Grüße, \"Ana\""
assert [x["JsonRPCAction"]["method"] for x in ask("query", "  ")["result"]] == ["read", "stop"]
ask("stop")
voice, want = Voice(top), open(os.path.join(here, "expected.txt")).read().split("\n")
for i, line in enumerate(open(os.path.join(here, "sentences.txt"), encoding="utf-8").read().splitlines()):
    h, pcm = 0x811C9DC5, voice.say(line)
    for b in pcm:
        h = (h ^ b) * 0x01000193 & 0xFFFFFFFF
    assert want[i] == f"{i + 1} {len(pcm) // 2} {h}", line
print(i + 1, "of 50 sentences match, sample for sample")
