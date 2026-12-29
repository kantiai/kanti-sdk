# Kanti Tiny for PlatformIO

Run `engine/package.sh platformio` in the `boards` folder.
Copy dist/platformio to lib/kanti-tts in your Arduino framework project.

```cpp
#include <KantiTTS.h>
int sendPCM(const int16_t *p, size_t n, void *) {
  return Serial.write((const uint8_t *)p, 2*n) == 2*n ? 0 : 1;
}
auto r = KantiTTS::stream("Hello.", sendPCM);
```

Run the last line in a worker after starting Serial. The optional last arguments are a context
and a seed (default 0x5EED1234). KantiTTS::sampleRate is 24000.
Use `KantiTTS::say(text, pcm, capacity)` to fill a signed 16-bit mono array.
Check r.status for KANTI_EMPTY or KANTI_BUSY. r.count is in samples.

| Example | Board | Connect to |
|---|---|---|
| Serial | S3 or C3 USB serial port | Computer USB |

Build from dist/platformio/example with `pio run -j 1 -e s3` or `pio run -j 1 -e c3`.
After uploading, send one byte at 921600 baud. Read 79,104 bytes of PCM.
