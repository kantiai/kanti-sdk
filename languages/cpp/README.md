# kanti-tts for C++17

This C++17 header (`kanti.hpp`) wraps `libkanti`, which holds the engine and the voice in 254 KB. It gives you RAII buffers, streaming callbacks, `std::future` async synthesis and typed `kanti::Error` exceptions.

## Install

Install `libkanti`, then copy the header next to it. Set `PREFIX` if you do not want `/usr/local`.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/c install PREFIX=/usr/local
cp languages/cpp/include/kanti.hpp /usr/local/include/
```

Compile with `c++ -std=c++17 app.cpp $(pkg-config --cflags --libs kanti)`. With CMake, use `languages/cpp/CMakeLists.txt` and link `Kanti::cpp`.

## Example

```cpp
#include "kanti.hpp"

int main() {
    kanti::wav_to_file("Your coffee is ready.", "kanti.wav");
    return 0;
}
```

## Build from source and test

```sh
make -C languages/cpp test
```

## API

- `kanti::say(text, seed = kanti::kDefaultSeed)` returns `std::vector<int16_t>` (24 kHz mono PCM).
- `kanti::stream(text, callback, seed = kanti::kDefaultSeed)` calls `callback(const int16_t*, size_t)` with up to 192 samples per chunk; return `false` to abort early.
- `kanti::wav(text, seed = kanti::kDefaultSeed)` returns `std::vector<uint8_t>` WAV bytes.
- `kanti::wav_to_file(text, path, seed = kanti::kDefaultSeed)` writes a WAV file atomically.
- `kanti::say_async(text, seed)` and `kanti::wav_async(text, seed)` run synthesis off the caller thread.
- Empty text throws `kanti::Error` with `code() == kanti::ErrorCode::EmptyText`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
