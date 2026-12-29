#!/usr/bin/env python3
"""Standalone example of Kanti Tiny Jupyter extension engine."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_jupyter import KantiJupyterEngine

engine = KantiJupyterEngine()
wav = engine.say_wav("Cell finished in 24 seconds with validation loss 0.14.")
html = engine.wav_to_html(wav, autoplay=True)
print(f"Generated {len(wav)} bytes WAV, HTML audio tag length {len(html)}")
