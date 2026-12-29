#!/bin/sh
set -eu
mkdir -p construct/build
unzip -oq construct/kanti-tts.c3addon -d construct/build
jsonschema validate "$C3_SDK/plugin.addon.schema.json" construct/build/addon.json
jsonschema validate "$C3_SDK/plugin.lang.schema.json" construct/build/lang/en-US.json
jsonschema validate "$C3_SDK/aces.schema.json" construct/build/aces.json
echo 'Construct schemas 3/3'
