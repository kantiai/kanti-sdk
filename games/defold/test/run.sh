#!/bin/bash
set -euo pipefail
export LUA_PATH="defold/?.lua;;"
export LUA_CPATH='native/build/?.so;;'
"$LUA51/lua" native/lua-proof.lua defold | python3 native/lua-check.py defold
