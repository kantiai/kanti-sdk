# libkanti (Shared C Library)

English text to speech in 251 KB, engine included.

`libkanti` wraps the Kanti Tiny C99 engine in a thread-safe, ABI-versioned shared and static library for macOS, Linux (glibc and musl), and Windows. All calls to the static engine state are serialised behind a mutex.

## Install

Build and install into `/usr/local` (or set `PREFIX`):

```sh
make -C languages/c install PREFIX=/usr/local
```

Or with CMake:

```sh
cmake -S languages/c -B languages/c/build-cmake -DCMAKE_BUILD_TYPE=Release
cmake --build languages/c/build-cmake
cmake --install languages/c/build-cmake
```

Then link with `pkg-config --cflags --libs kanti` or CMake `find_package(Kanti REQUIRED)` and `Kanti::kanti`.

## Example

```c
#include "kanti.h"

int main(void) {
    return kanti_wav_to_file("Your coffee is ready.", 0, "kanti.wav") != KANTI_OK;
}
```

Full example: `example/main.c`.

## Build from source and test

```sh
make -C languages/c test
```

## API summary

- `kanti_say(text, seed, &pcm, &len)` returns 24 kHz mono signed 16-bit PCM (`kanti_free` releases it).
- `kanti_stream(text, seed, cb, user)` delivers up to 192 samples (8 ms) per callback; return non-zero from `cb` to abort early.
- `kanti_wav(text, seed, &wav, &len)` returns a complete 24 kHz mono 16-bit WAV buffer (`kanti_free` releases it).
- `kanti_wav_to_file(text, seed, path)` writes a WAV atomically.
- `kanti_version()`, `kanti_abi_version()`, `kanti_sample_rate()` (24000), `kanti_default_seed()` (`0x5EED1234`), `kanti_strerror(err)`.
- Empty or whitespace-only text returns `KANTI_ERR_EMPTY_TEXT`.

## Cross-compilation

Build shared and static libraries for macOS (arm64, x86_64), Linux glibc (x86_64, arm64), Linux musl (x86_64, arm64), and Windows (x86_64, x86) using Zig:

```sh
./languages/c/cross-build.sh
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
