# Kanti Tiny for boards

Send English text to a board and get signed 16-bit mono audio at 24 kHz.
Clone the repository first. The commands in these guides run from this `boards` folder.

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/boards
```

Start with [KantiTTS for Arduino](arduino/README.md). Its examples send PCM over serial,
play a complete phrase through an I2S amplifier and write a WAV to microSD.

| Use | SDK and examples |
|---|---|
| Arduino and PlatformIO | [Arduino](arduino), [PlatformIO](platformio), [Teensy 4.1](teensy) |
| Vendor SDKs | [ESP-IDF](esp-idf), [Pico 2 PIO](pico), [STM32 HAL](stm32) |
| Connected devices | [ESPHome and Home Assistant](esphome), [Zephyr](zephyr) |
| Code and recipes | [MicroPython](micropython), [Rust](rust), [CircuitPython playback](circuitpython), [TinyGo serial](tinygo) |
| RTOS integration | [Mbed OS](mbed), [NuttX](nuttx), [RIOT](riot) |

## C interface

```c
#include "kanti.h"
static int16_t pcm[48000];
kanti_result greeting(void) {
    return kanti_say("Hello, I am Kanti.", KANTI_SEED, pcm, 48000);
}
```

Allow 48 KB of buffer per second of audio. For long text use
`kanti_stream(text, seed, sink, context)`. Return zero after using each block of up to 192
samples. Copy the samples before returning if the driver uses DMA. The player must buffer
enough audio to keep up with the output clock. The examples that play sound render first.

KANTI_SEED is 0x5EED1234. The engine owns one static workspace. Use a worker on systems
with a user interface. A second request gets KANTI_BUSY. Blank input gives KANTI_EMPTY.
A failed callback stops delivery. KANTI_NO_SPACE means a buffer was too small.
The result count is in samples, including any complete blocks delivered before an error.

## Build and package

Run `engine/package.sh pico` for a self-contained Pico tree, substituting another folder name
for a different platform. Arduino installs directly from arduino/KantiTTS.
Use `rust/package.sh` to stage both Rust crates.
Run `python3 engine/archive.py` from a clean Git checkout to assemble zip files in dist.
Use a fresh dist folder for release builds.

The shared source lives under arduino/KantiTTS/src. To refresh from the matching frozen
release run `TMPDIR="$PWD/dist" engine/sync.sh /absolute/path/to/github` after `mkdir -p dist`.
This verifies SHA256SUMS, copies the original C and builds the flash tables.
The .inc suffix keeps Arduino from compiling both engine variants.
Use strict floating point and disable contraction. Keep LICENSE, NOTICE and CMUDICT-LICENSE with each copy.
