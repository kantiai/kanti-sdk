#!/bin/sh
# From the repository root on Apple silicon with Python 3.9 or later.
set -eu
export PIP_NO_INDEX=1
scratch=$(mktemp -d "${TMPDIR:?}/check.XXXXXXXX")
trap 'python3 -c "import shutil,sys; shutil.rmtree(sys.argv[1])" "$scratch"' EXIT
target="$scratch/wheel"
python3 -m pip install --no-deps --target "$target" python/dist/*macosx*arm64.whl
export PYTHONPATH="$target"
python3 -S python/test/proof.py
python3 python/test/proof.py
"$target/bin/kanti-tts" "$(head -1 test/sentences.txt)" "$scratch/out.wav"
python3 - "$scratch/out.wav" <<'PY'
import sys
import wave
with wave.open(sys.argv[1]) as f:
    assert (f.getnframes(), f.getframerate(), f.getnchannels(), f.getsampwidth()) == (74112, 24000, 1, 2)
    h = 2166136261
    for byte in f.readframes(74112):
        h = (h ^ byte) * 16777619 & 0xffffffff
    assert h == 1799406698
    print('installed CLI passed')
PY
python3 -m pip wheel --no-cache-dir --no-deps --no-build-isolation -w "$scratch/native" python/dist/*.tar.gz
python3 -m pip install --no-deps --target "$scratch/source" "$scratch"/native/*.whl
PYTHONPATH="$scratch/source" python3 -S python/test/proof.py
