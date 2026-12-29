# Kanti Tiny for Zephyr

Run `engine/package.sh zephyr`. Add the full path of dist/zephyr to EXTRA_ZEPHYR_MODULES.
Set CONFIG_KANTI_TTS=y. Use a worker with a 12 KiB stack and space for 270 KB of static data.

```c
#include "kanti.h"
static int count(const int16_t *p, size_t n, void *ctx) {
    *(size_t *)ctx += n;
    return 0;
}
```

Pass this callback and a pointer to a zeroed size_t to `kanti_stream("Hello.", KANTI_SEED, count, &total)`.

| Example | Board | Connect to |
|---|---|---|
| Block count | NUCLEO-H743ZI2 ST-LINK USB | Computer USB serial console |

Build from dist/zephyr in a Zephyr environment with
`west build -b nucleo_h743zi example -- -DEXTRA_ZEPHYR_MODULES="$PWD"`.
