# Kanti TTS for ESP-IDF

**Your ESP32 talks.** Text to speech (TTS) made on the chip: a small English voice for the ESP32-S3, ESP32-C3 and ESP32-P4. No Wi-Fi, no cloud and no API key.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=esp-registry&utm_medium=listing)

[![Play the film with sound: a real ESP32-C3 speaks](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/film.jpg)](https://kantiai.com/?utm_source=esp-registry&utm_medium=listing#board)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=esp-registry&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Start

1. In your project folder:

```sh
idf.py add-dependency "kantiai/kanti-tts"
```

2. In your program, from a task with a 12 KB stack:

```c
#include "kanti.h"

static int play(const int16_t *pcm, size_t samples, void *user) {
    /* send this block to i2s_channel_write */
    return 0;
}

kanti_stream("Your parcel is here.", KANTI_SEED, play, NULL);
```

3. `idf.py set-target esp32s3 build flash monitor`

The sound is 24 kHz, 16-bit, mono, and comes in blocks of up to 192 samples. To hear it, send the blocks to an I2S amplifier such as the MAX98357A.

The example needs only a USB cable. It prints how much sound the chip made.

## Functions

- `kanti_stream(text, seed, callback, user)` makes the sound block by block. Return 0 from the callback to go on.
- `kanti_say(text, seed, pcm, capacity)` fills your own array. Capacity counts samples.
- The result has a `status` and a `count` of samples. `KANTI_BUSY` means that another task is speaking. `KANTI_EMPTY` means that there was no text.

## Both cores

On the ESP32-S3 and ESP32-P4 the component uses the vector unit and both cores. Your callback then runs in a task on core 1 with a 6 KB stack, so keep large arrays out of it. Start the voice from a task on core 0 for the full speed. To run everything in your own task, turn off **Kanti Tiny > Use both cores** in `idf.py menuconfig`.

The ESP32-P4 is faster still with its PSRAM and a larger cache. Copy the lines from `example/sdkconfig.defaults.esp32p4`. They take about 610 KB of PSRAM.

It needs ESP-IDF 5.2 or later. The ESP32-C3 has no floating point unit and takes about 6 seconds for each second of speech, so make the message before you need it there.

## Licence

Apache-2.0 for the code and the voice. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
