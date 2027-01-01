# kanti-tts for Lua

`kanti_tts` is a C module for Lua 5.1 through 5.5. It compiles the Kanti Tiny engine and voice (251 KB) into one file and serialises calls behind a lock.

## Install

Build the rock from a clone with LuaRocks:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
luarocks make languages/lua/kanti-tts-1.0.1-1.rockspec
```

Without LuaRocks, run `make -C languages/lua` and put `languages/lua/kanti_tts.so` on your `package.cpath`.

## Example

```lua
local kanti = require("kanti_tts")
kanti.wav_to_file("Your coffee is ready.", "kanti.wav")
```

## Build from source and test

```sh
make -C languages/lua test
```

## API

- `kanti.sample_rate` is `24000`; `kanti.default_seed` is `0x5EED1234`.
- `kanti.say(text [, seed])` returns little-endian 16-bit PCM bytes and sample count.
- `kanti.stream(text, on_samples [, seed])` calls `on_samples(chunk_bytes, count)` with up to 192 samples per chunk; return `false` to abort early.
- `kanti.wav(text [, seed])` returns a complete 24 kHz mono WAV byte string.
- `kanti.wav_to_file(text, path [, seed])` writes a WAV file atomically.
- Empty or whitespace-only text raises an error.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
