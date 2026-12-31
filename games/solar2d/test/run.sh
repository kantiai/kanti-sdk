#!/bin/bash
# Unpacks the Mac plugin as Solar2D does, loads it in Lua 5.1 on both kinds of Mac and compares 50 sentences.
# Solar2D's own require first looks for plugin.kanti and then for plugin_kanti; the preload line does the same.
set -euo pipefail
box=native/build/solar2d-run; rm -rf "$box"; mkdir -p "$box"
tar xzf solar2d/plugin/mac-sim.tgz -C "$box"
export LUA_PATH="solar2d/?.lua;;" LUA_CPATH="$box/?.dylib" LUA_INIT='package.preload["plugin.kanti"]=function() return require("plugin_kanti") end'
for arch in arm64 x86_64; do
  arch -$arch "$LUA51/lua" native/lua-proof.lua solar2d | python3 native/lua-check.py "solar2d $arch"
done
