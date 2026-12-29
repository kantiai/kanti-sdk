# Kanti Tiny for Teensy 4.1

Install arduino/KantiTTS in your sketchbook libraries folder. If using the standalone download, install the extracted folder as KantiTTS. Select Teensy 4.1.
Choose Faster or Fast with standard floating point.

```cpp
#include <KantiTTS.h>
DMAMEM int16_t pcm[48000];
void setup() {
  auto r = KantiTTS::say("Hello.", pcm, 48000);
}
void loop() {}
```

| Example | Teensy | Connect to |
|---|---|---|
| HelloTeensy | Built-in microSD slot | FAT microSD card |
| HelloTeensy | USB device socket | Computer USB |

Build with `arduino-cli compile -j 1 -b teensy:avr:teensy41 --library ../arduino/KantiTTS example/HelloTeensy`.
Inside the assembled library use `--library .` instead. The example replaces KANTI.RAW. Listen with `ffplay -f s16le -ar 24000 -ac 1 KANTI.RAW`.
