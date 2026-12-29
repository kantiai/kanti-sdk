#!/usr/bin/env python3
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "ext"))
from kanti_lo import KantiLibreOfficeEngine
eng = KantiLibreOfficeEngine()
pcm = eng.say("LibreOffice Writer selection ready.")
print(f"Synthesized {len(pcm)} samples at {eng.sample_rate} Hz")
