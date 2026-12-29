# Kanti Tiny Shared WebAssembly Core

Compiles the unmodified C99 engine (`engine/kt.c`, `engine/g2p.c`) to standalone freestanding WebAssembly (`build/kanti.wasm`, ~268 KB) with no Emscripten, no WASI runtime, and no malloc.

## Build and prove

```sh
./core/wasm/build.sh
node core/wasm/test/proof.mjs
```

Build flags strictly enforce `-std=c99 -ffp-contract=off -fno-fast-math '-DKT_WEIGHTS="kt_weights.h"'` so all 50 sentences in `test/sentences.txt` match `test/expected.txt` sample for sample.
