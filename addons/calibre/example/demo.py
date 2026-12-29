#!/usr/bin/env python3
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "plugin"))
from kanti_calibre import KantiCalibreEngine

eng = KantiCalibreEngine()
out_dir = os.path.dirname(os.path.abspath(__file__))
files = eng.render_chapters_to_wav([("Chapter 1", "<p>Welcome to your offline audiobook.</p>")], out_dir)
print("Rendered:", files)
