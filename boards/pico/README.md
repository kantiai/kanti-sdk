# Kanti TTS for Raspberry Pi Pico 2

**Your Pico 2 talks.** Text to speech (TTS) made on the board itself: type a line in your program and a small English voice says it. No Wi-Fi, no SD card and no API key.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=raspberrypi&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=raspberrypi&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Wire it

| Pico 2 | MAX98357A amplifier |
|---|---|
| GP9, pin 12 | DIN |
| GP10, pin 14 | BCLK |
| GP11, pin 15 | LRC |
| VBUS, pin 40 | VIN |
| GND, pin 13 | GND |
| Speaker + and - | OUT+ and OUT- |

## Say hello

With the [Pico SDK](https://github.com/raspberrypi/pico-sdk) installed and `PICO_SDK_PATH` set:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/boards && engine/package.sh pico && cd dist/pico
cmake -S example -B build -DPICO_BOARD=pico2 && cmake --build build
```

Hold BOOTSEL, plug the board in and copy `build/hello.uf2` to the drive. It says "Hello, I am Kanti."

## In your own program

Copy `dist/pico` into your project. In `CMakeLists.txt`:

```cmake
add_subdirectory(pico)
target_link_libraries(my_program kanti_tts)
```

```c
#include "kanti.h"

static int16_t pcm[48000]; /* two seconds at 24000 Hz */

void hello(void) {
    kanti_result r = kanti_say("The kettle is ready.", KANTI_SEED, pcm, 48000);
    /* r.count samples are in pcm */
}
```

For longer lines use `kanti_stream`: it hands over up to 192 samples at a time, as they are made. The first Pico has too little RAM for the voice.

**Other languages on the same board:** [MicroPython firmware with the voice inside](https://github.com/kantiai/kanti-tts-micropython), [Arduino](https://github.com/kantiai/KantiTTS), [Rust](../rust), [TinyGo](../tinygo).

## Licence

Apache-2.0 for the code and the voice. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
