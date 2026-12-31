#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist/rust
for crate in kanti-tts-embedded kanti-tts-embedded-sys; do
  mkdir -p "dist/rust/$crate"
  cp -R rust/$crate/src rust/$crate/{Cargo.toml,NOTICE,LICENSE,CMUDICT-LICENSE,README.md} "dist/rust/$crate/"
done
cp rust/{Cargo.toml,kanti-tts-embedded-sys/build.rs} dist/rust/
mv dist/rust/build.rs dist/rust/kanti-tts-embedded-sys/
mkdir -p dist/rust/kanti-tts-embedded-sys/native
cp -R arduino/KantiTTS/src/. dist/rust/kanti-tts-embedded-sys/native/
cp -R rust/kanti-tts-embedded-sys/bare dist/rust/kanti-tts-embedded-sys/
