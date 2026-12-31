#!/bin/bash
# Makes the four plugin files that Solar2D downloads by itself: Mac, iPhone, iPhone Simulator, Android.
# LUA51 is the src folder of Lua 5.1. NDK is toolchains/llvm/prebuilt/SYSTEM of an Android NDK.
set -euo pipefail
cd "$(dirname "$0")/.."
B=native/build/solar2d; rm -rf "$B"; mkdir -p "$B" solar2d/plugin
C=(-O3 -std=c99 -ffp-contract=off -fno-fast-math -fvisibility=hidden '-DKT_WEIGHTS="kt_weights.h"' -Iengine)
CC=(-O2 -std=c++14 -fvisibility=hidden -I"$LUA51")
compile() { local out=$1; shift; "$1" "${@:3}" "${C[@]}" -c native/kanti.c -o "$out-c.o"; "$2" "${@:3}" "${CC[@]}" -c native/lua.cpp -o "$out-l.o"; }
pack() { tar --format ustar --uid 0 --gid 0 --uname '' --gname '' -C "$B/$1" -czf "solar2d/plugin/$1.tgz" $(ls "$B/$1"); }
metadata() { cat > "$B/$1/metadata.lua" <<LUA
local metadata = {
	plugin = {
		format = "$2",
		staticLibs = { $3 },
		frameworks = {},
		frameworksOptional = {},
	},
}
return metadata
LUA
}

mkdir -p "$B/mac-sim"
for arch in arm64 x86_64; do
  compile "$B/mac-$arch" clang clang++ -arch $arch -mmacosx-version-min=10.13
  clang++ -arch $arch -mmacosx-version-min=10.13 -bundle -undefined dynamic_lookup "$B/mac-$arch"-*.o -o "$B/mac-$arch.dylib"
done
lipo -create "$B"/mac-*.dylib -output "$B/mac-sim/plugin_kanti.dylib"
strip -x "$B/mac-sim/plugin_kanti.dylib"; codesign -s - -f "$B/mac-sim/plugin_kanti.dylib" 2>/dev/null
pack mac-sim

apple() { # folder, SDK, target ends
  local folder=$1 sdk=$2 root; shift 2; root=$(xcrun --sdk $sdk --show-sdk-path); mkdir -p "$B/$folder"
  for target in "$@"; do
    compile "$B/$folder-${target%%-*}" clang clang++ -target "$target" -isysroot "$root"
    libtool -static -o "$B/$folder-${target%%-*}.a" "$B/$folder-${target%%-*}"-*.o
  done
  lipo -create "$B/$folder"-*.a -output "$B/$folder/libplugin.kanti.a"
  metadata $folder staticLibrary '"plugin.kanti", "c++"'; pack $folder
}
apple iphone iphoneos arm64-apple-ios12.0
apple iphone-sim iphonesimulator arm64-apple-ios14.0-simulator x86_64-apple-ios12.0-simulator

mkdir -p "$B/android"
while read -r abi target; do
  # The game brings liblua.so. This one is only for the linker, so that a missing name stops the build.
  "$NDK/bin/clang" --target=$target -w -shared -fPIC -Wl,-soname,liblua.so $(ls "$LUA51"/l*.c | grep -vE '/luac?\.c$') -lm -o "$B/liblua.so"
  compile "$B/$abi" "$NDK/bin/clang" "$NDK/bin/clang++" --target=$target -fPIC
  mkdir -p "$B/android/jniLibs/$abi"
  "$NDK/bin/clang++" --target=$target -shared -static-libstdc++ -s -Wl,--no-undefined,-z,max-page-size=16384,--exclude-libs,ALL \
    -Wl,-soname,libplugin.kanti.so "$B/$abi"-*.o "$B/liblua.so" -o "$B/android/jniLibs/$abi/libplugin.kanti.so"
done <<'T'
arm64-v8a aarch64-linux-android21
armeabi-v7a armv7a-linux-androideabi21
x86 i686-linux-android21
x86_64 x86_64-linux-android21
T
cp "$B/android/jniLibs/armeabi-v7a/libplugin.kanti.so" "$B/android/"
metadata android sharedLibrary '"plugin.kanti"'; pack android
ls -l solar2d/plugin
