# Kanti Tiny for RIOT

Run `engine/package.sh riot`. Add the absolute path of dist/riot/kanti_tts to
EXTERNAL_MODULE_DIRS and add kanti_tts to USEMODULE. Keep src beside kanti_tts.
Reserve 12 KiB for the calling thread and 270 KB of static RAM.

```c
#include "kanti.h"
static int16_t pcm[48000];
int announce(void) {
    return kanti_say("Hello.", KANTI_SEED, pcm, 48000).status;
}
```

| Example | Pico 2 | Connect to |
|---|---|---|
| Sample count | GP0 TX, GND | USB UART RX (3.3 V), GND |

Set RIOTBASE to the RIOT checkout. Build in dist/riot/example with `make -j1 BOARD=rpi-pico-2-arm`.
