#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p test/build
shasum -a 256 -c SHA256SUMS
cc -std=c99 -O3 -ffp-contract=off -fno-fast-math -Iengine '-DKT_WEIGHTS="kt_weights.h"' test/bytes.c engine/kt.c engine/g2p.c -o test/build/bytes
test/build/bytes < test/sentences.txt >test/build/reference.pcm
export KANTI_PCM_REFERENCE="$PWD/test/build/reference.pcm"
trap 'rm -f "$KANTI_PCM_REFERENCE"' EXIT
node test/bytes.mjs
bash unity/test/mono.sh
PYTHONPATH=native python3 - <<'PY'
import os
from kanti_voice import say,stream
with open(os.environ["KANTI_PCM_REFERENCE"],"rb") as raw:
    count=0
    for text in open("test/sentences.txt"):
        pcm=say(text.rstrip()).result()
        data=bytearray()
        stream(text.rstrip(),data.extend).result()
        assert pcm==data==raw.read(len(pcm))
        count+=1
    assert count==50 and not raw.read(1)
print("Python say and stream 50/50 byte equality")
PY
