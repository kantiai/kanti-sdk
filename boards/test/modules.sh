#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${RIOTBASE:?Path to RIOT 2026.10}"
d=$(mktemp -d "${TMPDIR:?}/modules.XXXXXXXX")
trap 'rm -rf "$d"' EXIT
if [ "$#" -eq 0 ]; then set -- mbed nuttx riot; fi
for pkg in "$@"; do
  engine/package.sh "$pkg"
  p=$PWD/dist/$pkg
  case $pkg in
    mbed)
      cmake -S "$p" -B "$d/build" -DCMAKE_BUILD_TYPE=Release
      cmake --build "$d/build" -j1
      objs=("$d/build/libkanti_tts.a")
      c++ -std=c++14 -I"$p/src" "$p/example/main.cpp" "${objs[@]}" -o "$d/app"
      "$d/app" ;;
    nuttx)
      cp -R "$p" "$d/nuttx"
      make -C "$d/nuttx" -j1
      objs=("$d/nuttx/libkanti.a")
      cc -I"$p/src" "$p/example/hello.c" "${objs[@]}" -o "$d/app"
      "$d/app" "$d/hello.pcm"
      test "$(wc -c < "$d/hello.pcm" | tr -d ' ')" = 79104 ;;
    riot)
      # Exercise the module compile rules in isolation on the host.
      RIOTMAKE="$RIOTBASE/makefiles" __RIOTBUILD_FLAG=1 BINDIR="$d/bin" CFLAGS="-O2" \
        make -C "$p/kanti_tts" -j1 RIOTBASE="$RIOTBASE" CC=cc
      objs=("$d/bin/kanti_tts/"*.o)
      cc -I"$p/src" "$p/example/main.c" "${objs[@]}" -o "$d/app"
      "$d/app" ;;
  esac
  cc -O2 -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"' -Dkt_say=reference -Dkt_init=ref_init -Dkt_ids=ref_ids -x c -c "$p/src/engine/kt.c.inc" -o "$d/ref.o"
  c++ -std=c++14 -O2 -I"$p/src" test/check.cpp "$d/ref.o" "${objs[@]}" -o "$d/check"
  "$d/check"
done
