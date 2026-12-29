#!/bin/bash
set -eu
mkdir -p love/build/host
cp love/test/headless/*.lua love/{kanti,voice}.lua love/build/host/
export KANTI_LIB="$PWD/love" KANTI_TEST="$PWD/test"
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy ALSOFT_DRIVERS=null
HOME="$TMPDIR" "$LOVE_BIN" "$PWD/love/build/host"
