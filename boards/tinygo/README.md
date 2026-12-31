# Kanti TTS for TinyGo

**Your Go board can talk.** Text to speech (TTS) that runs on the chip itself: the engine and a small English voice are in the package. No network, no SD card and no second board.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=tinygo&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=tinygo&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## A Pico 2 that speaks

Connect a MAX98357A amplifier: GP9 to DIN, GP10 to BCLK, GP11 to LRC, VBUS to VIN, GND to GND, and a small speaker to the output. Then:

```sh
git clone https://github.com/kantiai/kanti-tts-tinygo
cd kanti-tts-tinygo/example
tinygo flash -target=pico2 -opt=2 -stack-size=16kb .
```

## In your own program

```sh
go get github.com/kantiai/kanti-tts-tinygo
```

```go
package main

import kantitts "github.com/kantiai/kanti-tts-tinygo"

var pcm [96000]int16 // four seconds

func main() {
	n, err := kantitts.Say("The kettle is ready.", pcm[:])
	println(n, "samples", err)
}
```

Build with `-opt=2 -stack-size=16kb`. The voice needs the larger stack.

- `Say(text, pcm)` fills your buffer. One second is 24000 samples.
- `Stream(text, seed, out)` hands over up to 192 samples (8 ms) at a time, as they are made.
- `DefaultSeed` gives the reference voice.
- Errors: `ErrEmpty`, `ErrNoSpace`, `ErrNoSpeech`, `ErrBusy`.

## Boards

| Board | TinyGo target | Flash | RAM |
|---|---|---|---|
| Raspberry Pi Pico 2 and Pico 2 W | `pico2`, `pico2-w` | 357 KB | 271 KB |
| Teensy 4.1 | `teensy41` | 364 KB | 271 KB |
| NUCLEO-H753ZI | `nucleo-h753zi` | 353 KB | 275 KB |

These are whole programs with TinyGo's runtime. Chips with less than about 300 KB of RAM, such as the first Pico, are too small.

## Test

```sh
./test/check.sh
```

It builds the package for each board above. Then it speaks 50 sentences on a Cortex-M4 in QEMU and compares every sample with the reference: 50 of 50 match. It takes a few minutes.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
