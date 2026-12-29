# Play Kanti Tiny WAVs in CircuitPython

Use the Arduino SDCardWav sketch to produce hello.wav. Copy it to CIRCUITPY with
example/code.py. This recipe plays an existing file. Generate speech on the C++ board.

```python
import board, audiobusio, audiocore
audio = audiobusio.I2SOut(board.GP10, board.GP11, board.GP9)
with open("hello.wav", "rb") as f:
    audio.play(audiocore.WaveFile(f))
    while audio.playing: pass
```

| Pico 2 | 24 kHz I2S DAC (PCM5102A breakout in 3-wire mode) |
|---|---|
| GP10 | BCK |
| GP11 | LCK |
| GP9 | DIN |
| VBUS, GND | VIN on a 5 V breakout, GND |
| Powered speaker input | DAC line out |

Build the file generator with `arduino-cli compile -j 1 -b esp32:esp32:esp32s3 --library ../arduino/KantiTTS ../arduino/KantiTTS/examples/SDCardWav`.
