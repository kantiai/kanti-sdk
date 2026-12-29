# Kanti Tiny for NuttX

Run `engine/package.sh nuttx`. Copy dist/nuttx to apps/examples/kanti.
Enable CONFIG_EXAMPLES_KANTI and a writable filesystem. Use a target with 270 KB free
for static data and a 12 KiB task stack. Run `kanti /mnt/hello.pcm` from NSH.

```c
#include "kanti.h"
static int16_t pcm[48000];
int announce(void) {
    return kanti_say("Hello.", KANTI_SEED, pcm, 48000).status;
}
```

| Example | NUCLEO-H743ZI2 | Connect to |
|---|---|---|
| NSH PCM writer | ST-LINK USB | Computer serial console |

Build the archive in dist/nuttx with `make -j1 CC=arm-none-eabi-gcc AR=arm-none-eabi-ar CFLAGS="-mcpu=cortex-m7 -mthumb"`.
Match CPU and float ABI to the firmware. Rebuild the configured NuttX tree with `make -j1`.
