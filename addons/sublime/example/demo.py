#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_engine import KantiEngine

engine = KantiEngine()
wav = engine.say_wav("Sublime Text build finished in 8 seconds.")
out_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sublime-demo.wav")
with open(out_path, "wb") as f:
    f.write(wav)
print(f"Wrote {out_path} ({len(wav)} bytes, {engine.sample_rate} Hz)")
