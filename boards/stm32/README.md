# Kanti TTS for STM32

**Your STM32 can talk.** Text to speech (TTS) on the chip itself: the engine and a small English voice are in the package. No network, no SD card and no second chip.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=stm32&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=stm32&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Install

**STM32CubeMX, STM32CubeIDE and Keil MDK:** download `KantiAI.Kanti_TTS.1.0.1.pack` from [Releases](https://github.com/kantiai/kanti-tts-stm32/releases). In STM32CubeMX open Help, Manage embedded software packages, From Local. In Keil MDK open the file.

**CMake project from STM32CubeMX:** put this folder next to your `CMakeLists.txt` and add two lines after the executable:

```cmake
add_subdirectory(kanti-tts-stm32)
target_link_libraries(${CMAKE_PROJECT_NAME} PRIVATE kanti_tts)
```

## Speak

```c
#include "kanti.h"

static int16_t pcm[48000]; /* two seconds */

void hello(void) {
    kanti_result r = kanti_say("Hello.", KANTI_SEED, pcm, 48000);
    /* r.count samples: send them to SAI, I2S or the DAC at 24000 Hz */
}
```

`kanti_stream` hands over up to 192 samples (8 ms) at a time, as they are made. [`example/hello.c`](example/hello.c) sends them over a UART with the STM32 HAL.

## Chips

The voice needs about 340 KB of flash, 266 KB of RAM for `.bss` and a 12 KB stack. That fits STM32H7, for example the NUCLEO-H743ZI2: put `.bss` in AXI SRAM at `0x24000000`.

## Test

`test/qemu/run.sh` speaks 50 sentences on an emulated Cortex-M7 and compares every sample with the reference: 50 of 50 match. It needs QEMU, clang and lld.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
