# Kanti Tiny for Pico 2

Run `engine/package.sh pico` from the `boards` folder. Set PICO_SDK_PATH to your Pico SDK.
Use add_subdirectory with the assembled folder and link kanti_tts.

```c
#include "kanti.h"
static int16_t pcm[48000];
void hello(void) {
    kanti_result r = kanti_say("Hello.", KANTI_SEED, pcm, 48000);
}
```

The example renders first, then sends each sample twice to a stereo 48 kHz I2S amplifier.
Use `kanti_stream` for longer lines. Keep the engine on one worker.

| Pico 2 | MAX98357A |
|---|---|
| GP9, pin 12 | DIN |
| GP10, pin 14 | BCLK |
| GP11, pin 15 | LRC |
| VBUS, pin 40 | VIN |
| GND, pin 13 | GND |
| Speaker + and - | OUT+ and OUT- |

Build inside dist/pico with `cmake -S example -B build -DPICO_BOARD=pico2 && cmake --build build -j1`.
Copy build/hello.uf2 to the BOOTSEL drive.
