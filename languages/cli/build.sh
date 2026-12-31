#!/bin/sh
# Build the kanti command from a kanti-tts checkout for every desktop system with Zig 0.14.1.
# usage: languages/cli/build.sh /path/to/kanti-tts OUT_DIR
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
zig=${ZIG:-python3 -m ziglang}
version=1.0.1
build() { # target, name, extra
    dir="$out/kanti-$version-$2"
    mkdir -p "$dir"
    exe=kanti; extra=""
    case "$1" in *windows*) exe=kanti.exe; extra="-Drename=kanti_rename $here/win_rename.c" ;; esac
    (cd "$src" && $zig cc -target "$1" -s -O3 -std=c99 -ffp-contract=off -Iengine '-DKT_WEIGHTS="kt_weights.h"' \
        kanti.c engine/kt.c engine/g2p.c $extra -o "$dir/$exe" -lm)
    cp "$src/LICENSE" "$src/NOTICE" "$src/CMUDICT-LICENSE" "$dir/"
    (cd "$out" && case "$1" in
        *windows*) zip -qr "kanti-$version-$2.zip" "kanti-$version-$2" ;;
        *) tar czf "kanti-$version-$2.tar.gz" "kanti-$version-$2" ;;
    esac)
    rm -r "$dir"
}
build x86_64-windows-gnu windows-x64
build aarch64-windows-gnu windows-arm64
build x86_64-linux-musl linux-x64
build aarch64-linux-musl linux-arm64
build aarch64-macos.11.0 macos-arm64
build x86_64-macos.10.15 macos-x64
(cd "$out" && shasum -a 256 kanti-* > SHA256SUMS && cat SHA256SUMS)
