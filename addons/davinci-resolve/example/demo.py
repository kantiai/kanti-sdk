#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from KantiTinyVoice import KantiResolveEngine

engine = KantiResolveEngine()
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "resolve-cue.wav")
samples = engine.say_wav_file("Scene two, take one.", out)
print(f"Wrote {out} ({samples} samples at {engine.sample_rate} Hz)")
