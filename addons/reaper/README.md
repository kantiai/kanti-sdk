# Kanti Tiny for REAPER

This ReaScript writes a 24 kHz mono WAV line and inserts it on the selected REAPER track at the edit cursor.

## Install

1. Build the command line voice. REAPER can also find it on your `PATH` or through `KANTI_BIN`.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
```

2. In REAPER, open **Actions > Show Action List > New Action > Load ReaScript** and select `reaper/KantiTinyVoice.lua`.

## Example

```lua
local kanti = dofile("reaper/KantiTinyVoice.lua")
kanti.synthesize("core/native/build/kanti-tts", "Take two, rolling.", "take2.wav")
```

## Build from source

```sh
make -C core/native cli && lua reaper/test/proof.lua
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
