#!/bin/sh
# Needs: pip install kanti-tts pygame-ce
set -eu
cd "$(dirname "$0")/.."
[ -f test/sentences.txt ] || export KANTI_TEST=../test
PYTHONPATH=".:${PYTHONPATH:-}" python3 test/game.py
