#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
pkg=${1:?supply a platform directory}
case "$pkg" in
 esp-idf|platformio|pico|stm32|zephyr|teensy|micropython|esphome|mbed|nuttx|riot|circuitpython|tinygo) ;;
 *) echo "Unknown platform: $pkg" >&2; exit 1 ;;
esac
mkdir -p dist
dst="dist/$pkg"
if [ -e "$dst" ]; then mv "$dst" "$(mktemp -d dist/previous.XXXXXX)/$pkg"; fi
mkdir "$dst"
# Package tracked files only. In particular, exclude local secrets and build outputs.
git ls-files -z -- "$pkg" | tar -cf - --null -T - | tar xf - -C "$dst" --strip-components 1
cp LICENSE NOTICE CMUDICT-LICENSE "$dst/"
case "$pkg" in
  circuitpython|nuttx) ;;
  *)
    git ls-files -z -- arduino/KantiTTS/src | tar -cf - --null -T - | tar xf - -C "$dst" --strip-components 2
    cp test/{sentences.txt,expected.txt,check.cpp,run.sh} "$dst/test/"
    case "$pkg" in micropython|tinygo) ;; *) cp test/run.sh "$dst/test/check.sh" ;; esac ;;
esac
if [ "$pkg" = teensy ]; then
  cp arduino/KantiTTS/library.properties "$dst/"
  cp -R "$dst/example" "$dst/examples"
fi
echo "$dst"
