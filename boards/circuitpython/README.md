# Kanti voice lines in CircuitPython

**Your CircuitPython board says it.** Make a voice line on your computer with one command, copy it to CIRCUITPY, and play it when a button is pressed or a sensor wakes up.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=circuitpython&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=circuitpython&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Make the line

```sh
pip install kanti-tts
kanti-tts "The plants need water." hello.wav
```

Copy `hello.wav` to the CIRCUITPY drive.

## Play it

```python
import board, audiobusio, audiocore

audio = audiobusio.I2SOut(board.GP10, board.GP11, board.GP9)
with open("hello.wav", "rb") as f:
    audio.play(audiocore.WaveFile(f))
    while audio.playing:
        pass
```

| Pico 2 | I2S amplifier or DAC |
|---|---|
| GP10 | BCLK, BCK |
| GP11 | LRC, LCK |
| GP9 | DIN |
| VBUS, GND | VIN, GND |

The file is 24 kHz, 16-bit, mono: 48 KB for each second. The voice itself does not run inside CircuitPython. To make new sentences on the board, use the [MicroPython firmware with the voice inside](https://github.com/kantiai/kanti-tts-micropython) or the [Arduino library](https://github.com/kantiai/KantiTTS).

## Licence

Apache-2.0 for the code and the voice. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
