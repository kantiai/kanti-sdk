# Kanti Tiny for Mbed OS 6

Run `engine/package.sh mbed`. Copy dist/mbed to kanti beside mbed-os.
After adding mbed-os, use `add_subdirectory(kanti)` and
`target_link_libraries(${APP_TARGET} PRIVATE kanti_tts)`.
Set the main thread stack to 12288 bytes for the example.

```cpp
#include "KantiTTS.h"
static int16_t pcm[48000];
int main() {
    return KantiTTS::say("Hello.", pcm, 48000).status;
}
```

| Example | NUCLEO-H743ZI2 | Connect to |
|---|---|---|
| main.cpp | ST-LINK USB | Computer serial console |

Build the library from dist/mbed with `cmake -S . -B build && cmake --build build -j1`.
Use example/main.cpp as the application main to print the sample count.
