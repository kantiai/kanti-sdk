# Kanti Tiny for NUCLEO-H743ZI2

Run `engine/package.sh stm32`. Copy dist/stm32 as kanti next to the CubeMX project CMakeLists.txt.
Select AXI SRAM at 0x24000000 for .bss, reserve a 12 KiB stack and enable USART3 at 921600 8N1.
Add these lines after CubeMX creates its executable.

```cmake
add_subdirectory(kanti)
target_sources(${CMAKE_PROJECT_NAME} PRIVATE kanti/example/hello.c)
target_link_libraries(${CMAKE_PROJECT_NAME} PRIVATE kanti_tts)
```

```c
#include "kanti.h"
extern kanti_result hello(void);
void announce(void) {
    kanti_result r = hello();
}
```

Call announce after MX_USART3_UART_Init on a worker. The HAL callback writes each block before it returns.

| USART3 example | Connect to |
|---|---|
| PD8 TX | Onboard ST-LINK virtual COM RX via factory bridges |
| PD9 RX | Onboard ST-LINK virtual COM TX via factory bridges |
| ST-LINK USB | Computer USB |

Build with `cmake --preset Release && cmake --build --preset Release -j1`.
Capture 79,104 bytes and play them as signed 16-bit mono at 24000 Hz.
