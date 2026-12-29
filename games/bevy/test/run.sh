#!/bin/sh
set -eu
mkdir -p bevy/build
rustc --edition=2021 --crate-type=lib --crate-name kanti_tts -L native=native/build bevy/src/lib.rs -o bevy/build/libkanti_tts.rlib
rustc --edition=2021 --extern kanti_tts=bevy/build/libkanti_tts.rlib -L native=native/build bevy/test/main.rs -o bevy/build/proof
bevy/build/proof
