# Kanti Tiny SDKs, Desktop, and Home Systems

These packages bring Kanti Tiny to 14 more programming languages, and to screen readers, Home Assistant and local servers. The engine and its English voice are plain C99 and take 254 KB. They make 24 kHz mono 16-bit PCM and use no malloc inside the engine.

Every wrapper builds from the C sources in [`engine/`](engine/), which [`engine/sync.sh`](engine/sync.sh) checks against `SHA256SUMS`. Every wrapper offers `say`, `stream` and `wav`, uses the default seed `0x5EED1234`, puts calls to the engine behind a lock, and rejects empty text with a typed error.

Each guide starts from a clone of this repository, and its commands run from the repository root unless it says otherwise.

## Core C library

- [`c/`](c/README.md): Thread-safe, ABI-versioned `libkanti` shared and static library with `pkg-config` (`kanti.pc`), CMake config (`KantiConfig.cmake`), and cross-compilation script for macOS, Linux (glibc and musl), and Windows.

## Language bindings

- [`cpp/`](cpp/README.md): C++17 header-only wrapper (`kanti.hpp`) with RAII buffers and `std::future` async helpers.
- [`rust/`](rust/README.md): `kanti-tts-sys` (`no_std`) and `kanti-tts` (`std`) Cargo workspace.
- [`go/`](go/README.md): Go module with cgo backend and pure-Go `wazero` WebAssembly fallback when `CGO_ENABLED=0`.
- [`dotnet/`](dotnet/README.md): C# / .NET 8 library (`Kanti.Net` on nuget.org).
- [`java/`](java/README.md): Java library (`com.kantiai.kanti`) with JNI (Java 8+) and FFM (Java 22+) bindings.
- [`ruby/`](ruby/README.md): Ruby native C extension gem (`kanti-tts`) with GVL release.
- [`php/`](php/README.md): PHP 8.1+ FFI package (`kantiai/kanti-tts`).
- [`lua/`](lua/README.md): Lua C module and LuaRocks rockspec.
- [`zig/`](zig/README.md): Zig native package (`build.zig`).
- [`elixir/`](elixir/README.md): Elixir NIF (`kanti_tts`) running on BEAM dirty CPU schedulers.
- [`julia/`](julia/README.md): Julia `ccall` package (`KantiTts.jl`).
- [`perl/`](perl/README.md): Perl XS module (`Kanti::TTS`).
- [`ocaml/`](ocaml/README.md): OCaml C-stub binding (`kanti_tts`) with runtime lock release.
- [`nim/`](nim/README.md): Nim native module (`kanti_tts`).

## Ready-to-use desktop and home systems

- [`server/`](server/README.md): Local C99 HTTP/1.1 speech server (`POST /v1/audio/speech`, WAV and streaming PCM, binds to `127.0.0.1:8080` by default).
- [`docker/`](docker/README.md): Multi-stage `FROM scratch` Docker image wrapping static Linux musl `kanti-server`.
- [`home-assistant/`](home-assistant/README.md): Home Assistant Wyoming protocol TTS server and add-on definition.
- [`speech-dispatcher/`](speech-dispatcher/README.md): Speech Dispatcher output module (`sd_kanti`) for Linux screen readers.
- [`nvda/`](nvda/README.md): NVDA `SynthDriver` add-on (`kantiTiny`).
- [`windows-sapi/`](windows-sapi/README.md): Windows SAPI 5 `ISpTTSEngine` integration note.
- [`android-tts/`](android-tts/README.md): Android `TextToSpeechService` system voice integration note.
- [`mcp-server/`](mcp-server/README.md): Model Context Protocol stdio server giving AI assistants local speech tools.
- [`packaging/`](packaging/README.md): Nix flake for `libkanti`, `kanti-server` and `sd_kanti`.
- [`github-action/`](github-action/README.md): GitHub Action that turns a release changelog into a 24 kHz WAV clip.

## Sync engine source

```sh
./languages/engine/sync.sh /path/to/kanti-tts
./languages/engine/sync.sh --check
```

## Licence

Apache-2.0. Keep [`LICENSE`](LICENSE), [`NOTICE`](NOTICE), and [`CMUDICT-LICENSE`](CMUDICT-LICENSE) in every distribution.
