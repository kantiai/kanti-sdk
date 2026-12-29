# KantiTTS

Copy the `KantiTTS` folder into `libraries` in your Arduino sketchbook and reopen the IDE. On macOS that is `~/Documents/Arduino/libraries`, and on Linux it is `~/Arduino/libraries`.

```sh
git clone https://github.com/kantiai/kanti-sdk
cp -R kanti-sdk/boards/arduino/KantiTTS ~/Documents/Arduino/libraries/
```

Use the Espressif ESP32 core 3.3 or later. Select ESP32S3 Dev Module or ESP32C3 Dev Module.
Start with File > Examples > KantiTTS > HelloSerial.

```cpp
#include <KantiTTS.h>
static int16_t pcm[48000];
void setup() {
  auto result = KantiTTS::say("Hi.", pcm, 48000);
  if (result.status == KANTI_OK) { /* use result.count samples */ }
}
void loop() {}
```

The buffer example is for boards with room for another 96 KB. On C3 use
`KantiTTS::stream(text, callback, context)`. Return zero from the callback to accept a block.
Use or copy the samples before returning. Pass an optional seed last, default 0x5EED1234.
`KantiTTS::sampleRate` is 24000. PCM is signed 16-bit mono.
`speak(text, player)` calls the player's write for each block and then play with the sample rate.
See HelloSpeaker for a player that finishes synthesis before starting the clock.

Calls are synchronous. Use a worker in an interactive application. A second call gets KANTI_BUSY.
Blank text gives KANTI_EMPTY. KANTI_NO_SPACE means the destination filled up.
Stream long text to avoid keeping the whole sentence in RAM. C3 and Nano ESP32 use 126 phonemes per piece.
For a classic ESP32 use WROVER with PSRAM enabled. Its adapter reserves 76,288 bytes in
PSRAM once on the first call. KANTI_NO_SPACE also reports a failed PSRAM reservation.

## Wiring

Use one sketch at a time. Pin numbers below are GPIO numbers on S3 and C3 Dev Modules.

| Sketch | Board | Connect to |
|---|---|---|
| HelloSerial | USB | Computer USB |
| HelloSpeaker | GPIO4 | MAX98357A BCLK |
| HelloSpeaker | GPIO5 | MAX98357A LRC |
| HelloSpeaker | GPIO6 | MAX98357A DIN |
| HelloSpeaker | 5V, GND | MAX98357A VIN, GND |
| HelloSpeaker | MAX98357A OUT+, OUT- | Speaker +, - |
| SDCardWav | GPIO4 | 3.3 V microSD SCK |
| SDCardWav | GPIO5 | microSD MISO |
| SDCardWav | GPIO6 | microSD MOSI |
| SDCardWav | GPIO7 | microSD CS |
| SDCardWav | 3V3, GND | microSD VCC, GND |

Send a single byte at 921600 baud to HelloSerial, with line endings off.
Capture 79,104 bytes. Play with `ffplay -f s16le -ar 24000 -ac 1 hello.pcm`.
HelloSpeaker uses an initialized LittleFS partition with 100 KB free and overwrites /hello.pcm.
It interpolates to 48 kHz stereo for the amplifier. SDCardWav writes /hello.wav on a FAT card.
Use the USB example on other cores with a serial port.
On a blank partition, initialize LittleFS first with a filesystem uploader.
Use a partition scheme with data space for LittleFS. The sketch leaves the partition intact if mounting fails.

| Serial board | Arduino board selection | Setting |
|---|---|---|
| ESP32-S3 | ESP32S3 Dev Module | Match flash and PSRAM to the module |
| Nano ESP32 | Arduino Nano ESP32 in the Espressif core | USB CDC |
| ESP32-C3 | ESP32C3 Dev Module | Select the USB port wired to the computer |
| WROVER | ESP32 Wrover Module | Enable PSRAM |
| ESP32-P4 | ESP32P4 Dev Module | Select the matching chip revision |
| Pico 2 | Raspberry Pi Pico 2 | Arm or RISC-V |
| Teensy | Teensy 4.1 | Faster |
| STM32 | Nucleo-144 | Nucleo H743ZI2 |

On all rows connect the board USB serial port to computer USB. For the Nucleo use ST-LINK USB.
For busy applications, allow memory for your board core, stack and audio driver in addition to the engine.

Build from the KantiTTS folder with
`arduino-cli compile -j 1 --library . -b esp32:esp32:esp32s3 examples/HelloSpeaker`.
