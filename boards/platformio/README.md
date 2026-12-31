# Kanti TTS for PlatformIO

**Your board talks.** Text to speech (TTS) made on the chip: a small English voice for the ESP32-S3 and ESP32-C3. No Wi-Fi, no cloud and no API key.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=platformio&utm_medium=listing)

[![Play the film with sound: a real ESP32-C3 speaks](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/film.jpg)](https://kantiai.com/?utm_source=platformio&utm_medium=listing#board)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=platformio&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

`platformio.ini`:

```ini
[env:s3]
platform = espressif32
board = esp32-s3-devkitc-1
framework = arduino
lib_deps = kantiai/kanti-tts
```

`src/main.cpp`:

```cpp
#include <Arduino.h>
#include <KantiTTS.h>

int play(const int16_t *pcm, size_t samples, void *) {
  // send this block to an I2S amplifier
  return 0;
}

void setup() { KantiTTS::stream("Your parcel is here.", play); }
void loop() {}
```

The sound is 24 kHz, 16-bit, mono, and comes in blocks of up to 192 samples. `KantiTTS::say(text, pcm, capacity)` fills your own array instead. The result has a `status` and a `count` of samples.

The [example](example) sends the sound over USB. It needs no speaker: `pio run -e s3 -t upload`, then send one byte at 921600 baud and save the 79,104 bytes that come back.

## Licence

Apache-2.0 for the code and the voice. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
