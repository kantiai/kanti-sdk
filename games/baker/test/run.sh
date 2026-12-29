#!/bin/sh
set -eu
python3 baker/build.py
node baker/test/proof.cjs
baker/kanti-lines baker/example/script.csv baker/build
lua roblox/test/check.lua
python3 uefn/test/check.py
python3 baker/test/page.py
