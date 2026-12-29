#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kanti_td import KantiTouchDesigner

td = KantiTouchDesigner()
floats = td.say_floats("TouchDesigner cue ready.")
print(f"Synthesized {len(floats)} float samples at {td.sample_rate} Hz")
