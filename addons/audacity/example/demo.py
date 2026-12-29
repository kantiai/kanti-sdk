#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_audacity_pipe import KantiAudacityEngine, format_import_command

engine = KantiAudacityEngine()
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "audacity-track.wav")
samples = engine.say_wav_file("Welcome to the podcast.", out)
print(f"Synthesized {samples} samples -> {format_import_command(out)}")
