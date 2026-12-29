#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tinygo build -p 1 -target=pico2 -o "${TMPDIR:?}/hello.uf2" example/main.go
