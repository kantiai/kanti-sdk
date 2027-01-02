#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
dest=unity/Assets/KantiTiny/Runtime/Plugins
mkdir -p "$dest"/{Android/arm64-v8a,Android/armeabi-v7a,iOS}
args=(-std=c99 -O3 -fno-fast-math -ffp-contract=off -Iengine '-DKT_WEIGHTS="kt_weights.h"' engine/kt.c engine/g2p.c native/voice.c)
cc -bundle -arch arm64 -arch x86_64 "${args[@]}" -o "$dest/kanti.bundle"
bash native/cross.sh "$dest/x86_64"
export PATH="${LLVM:-/opt/homebrew/opt/llvm}/bin:$PATH"
for spec in aarch64-linux-android23:arm64-v8a armv7a-linux-androideabi23:armeabi-v7a; do
  extra=""
  if [[ $spec == armv7* ]]; then extra=native/arm.c; else
    # The engine asks libc.so whether the processor has the dot product. This libc.so is only for the linker.
    mkdir -p native/build
    echo 'unsigned long getauxval(unsigned long t) { return t; }' | clang --target="${spec%:*}" -fuse-ld=lld -shared -nostdlib -ffreestanding -Wl,-soname,libc.so -x c - -o native/build/libc.so
    extra="-Wl,--no-as-needed native/build/libc.so"
  fi
  clang --target="${spec%:*}" -fuse-ld=lld -shared -fPIC -ffreestanding -nostdlib -fvisibility=hidden -Wl,-z,defs,-z,max-page-size=16384,-soname,libkanti.so -Inative/bare "${args[@]}" native/bare/string.c $extra -o "$dest/Android/${spec#*:}/libkanti.so"
  llvm-nm -u "$dest/Android/${spec#*:}/libkanti.so"
done
cp engine/*.h "$dest/iOS/"
cp engine/kt_fast.inc engine/kt_math.inc engine/kt_simd.inc "$dest/iOS/"
for f in engine/kt.c engine/g2p.c native/voice.c; do
  (echo '#if __FAST_MATH__'; echo '#error Disable fast math for Kanti'; echo '#endif'; echo '#pragma clang fp contract(off)'; echo '#define KT_WEIGHTS "kt_weights.h"'; cat "$f") > "$dest/iOS/$(basename "$f")"
done
python3 unity/plugin.py
