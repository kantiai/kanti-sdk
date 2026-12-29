# Kanti Tiny Shared Native C Library and CLI

Compiles the unmodified C99 engine (`engine/kt.c`, `engine/g2p.c`) into:
- `build/libkanti.dylib` (macOS) / `build/libkanti.so` (Linux) / `kanti.dll` (Windows): mutex-serialized C API (`kanti_init`, `kanti_stream`, `kanti_say_pcm`, `kanti_say_wav`, `kanti_say_wav_file`, `kanti_free`).
- `build/kanti-tts`: command-line binary (`--stdin`, `--stdout`, `-o out.wav`, `--seed`, `--lines`).

## Build and prove

```sh
make -C core/native test
```

Cross-compile all 5 OS/arch targets (`darwin-arm64`, `darwin-x86_64`, `linux-x86_64`, `linux-aarch64`, `windows-x86_64`) with Zig:

```sh
./core/native/build-cross.sh
```

Built with `-O3 -std=c99 -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"'`.
