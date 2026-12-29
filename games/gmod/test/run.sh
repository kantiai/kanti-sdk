#!/bin/sh
set -eu
python3 gmod/build.py baker/build
luac -p gmod/addon/lua/autorun/client/kanti.lua
python3 - <<'PY'
from pathlib import Path
import wave
files=list(Path('gmod/addon/sound/kanti').glob('*.wav'))
assert len(files)==3
for f in files:
 with wave.open(str(f)) as w:assert (w.getsampwidth(),w.getnchannels(),w.getframerate())==(2,1,44100)
print('Garry audio 3/3 44.1 kHz')
PY
