# Kanti Tiny for ESP-IDF

Copy the component to components/kanti-tts. Use ESP-IDF 5.2 or later.
From the `boards` folder run `engine/package.sh esp-idf` to assemble it in dist/esp-idf.

```c
#include "kanti.h"
static int output(const int16_t *p, size_t n, void *ctx) {
    return fwrite(p, sizeof(*p), n, (FILE *)ctx) == n ? 0 : 1;
}
kanti_result r = kanti_stream("Hello.", KANTI_SEED, output, file);
```

Include stdio.h and pass an open binary file from a worker. The callback gets up to 192 mono
samples at KANTI_SAMPLE_RATE (24000 Hz). Return zero after consuming the block.
Use `kanti_say(text, seed, pcm, capacity)` for a caller-owned array. Capacity and count are in samples.
KANTI_BUSY means another call owns the engine. KANTI_EMPTY means blank input.
Use the default seed 0x5EED1234 or pass a uint32_t.

| Example | Board | Connect to |
|---|---|---|
| Peak meter | C3 or S3 USB serial port | Computer USB |

Build from source in example with `idf.py set-target esp32c3 && idf.py build`.
Use `idf.py flash monitor` to read the count and peak. Choose esp32s3 for S3.
