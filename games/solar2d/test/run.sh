#!/bin/bash
set -euo pipefail
export LUA_PATH="solar2d/?.lua;;"
export LUA_CPATH='native/build/?.so;;'
"$LUA51/lua" native/lua-proof.lua solar2d | python3 native/lua-check.py solar2d
