# Kanti Tiny for Anki

This Anki add-on makes 24 kHz WAV pronunciation audio for many cards at once. It saves the files in `collection.media` and puts `[sound:kanti_...wav]` tags into your cards. The voice runs on your computer.

## Install

Build the add-on:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
./anki/build.sh
```

In Anki, open **Tools > Add-ons > Install from file...** and select `anki/dist/kanti-tts.ankiaddon`. The commands build the voice library for your own computer. To make one package for macOS, Linux and Windows, install Zig 0.14.1 and run `./core/native/build-cross.sh` before the build script.

## Example

Select notes in the Anki Card Browser, choose **Edit > Generate Kanti Tiny Audio for Selected Notes**, and Anki writes offline WAV files for every selected note.

## Build from source

```sh
./core/native/build-cross.sh && ./anki/build.sh && python3 anki/test/proof.py
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
