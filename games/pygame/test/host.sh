#!/bin/sh
set -eu
export SDL_AUDIODRIVER=dummy SDL_VIDEODRIVER=dummy
export PYTHONPATH="native:pygame:${PYTHONPATH:-}"
python3 native/proof.py pygame
python3 pygame/test/host.py
