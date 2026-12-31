# Kanti TTS for Teensy 4.1

**Your Teensy talks.** Text to speech (TTS) made on the board itself, with a small English voice in the library. Nothing to record first, no Wi-Fi and no API key.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=pjrc&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=pjrc&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

1. In the Arduino IDE: Sketch, Include Library, Manage Libraries, search for `KantiTTS`, install.
2. Choose **Teensy 4.1**, and **Faster** or **Fast** under Optimize.
3. Put a FAT formatted card in the board's slot and open [HelloTeensy](example/HelloTeensy/HelloTeensy.ino). It writes "Hello, I am Kanti." to the card as `KANTI.RAW`.

Listen to the file on a computer: `ffplay -f s16le -ar 24000 -ac 1 KANTI.RAW`

## In your own sketch

```cpp
#include <KantiTTS.h>

DMAMEM int16_t pcm[48000];  // two seconds at 24000 Hz

void setup() {
  auto r = KantiTTS::say("The door is open.", pcm, 48000);
  // r.count samples are in pcm
}

void loop() {}
```

`KantiTTS::stream(text, callback, context)` hands over up to 192 samples at a time, as they are made. Return 0 to go on. The sound is 16-bit mono at 24000 Hz.

Build on the command line: `arduino-cli compile -b teensy:avr:teensy41 --library ../arduino/KantiTTS example/HelloTeensy`

## Licence

Apache-2.0 for the code and the voice. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
