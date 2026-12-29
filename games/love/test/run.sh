#!/bin/bash
set -euo pipefail
export LUA_PATH="love/?.lua;;"
export LUA_CPATH='native/build/?.so;;'
"$LUA51/lua" native/lua-proof.lua love | python3 native/lua-check.py love
