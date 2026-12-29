#!/usr/bin/env python3
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "addon"))
from kanti_anki import KantiAnkiEngine

eng = KantiAnkiEngine()
fname, tag, path = eng.generate_card_audio("<b>serendipity</b>", os.path.dirname(os.path.abspath(__file__)))
print(f"Generated {fname} -> {tag}")
