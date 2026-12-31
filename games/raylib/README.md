# Your raylib game can talk

`LoadWaveKanti("Welcome aboard.")` gives you a normal raylib `Wave` with a voice in it. One header, one C file, 254 KB, offline, no API key.

![A captain drawn in raylib with the line: Welcome aboard. The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=raylib&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

```sh
git clone https://github.com/kantiai/raylib-kanti
cd raylib-kanti
cc example/captain.c kanti/kanti.c -lraylib -lm -o captain && ./captain
```

In your own game, copy `kanti_raylib.h` and the `kanti` folder next to your code:

```c
#include "kanti_raylib.h"

int main(void)
{
    InitWindow(800, 450, "talk");
    InitAudioDevice();

    Wave wave = LoadWaveKanti("Welcome aboard. The ferry leaves at six.", 0);
    PlaySound(LoadSoundFromWave(wave));
    double start = GetTime();

    while (!WindowShouldClose()) {
        float mouth = GetWaveLoudness(wave, GetTime() - start);
        BeginDrawing();
        ClearBackground(DARKBLUE);
        DrawCircle(400, 225, 120, ORANGE);
        DrawRectangle(365, 260, 70, 5 + 50*mouth, BLACK);
        EndDrawing();
    }
}
```

```sh
cc game.c kanti/kanti.c -lraylib -lm
```

## The two functions

| Function | What it does |
|---|---|
| `Wave LoadWaveKanti(const char *text, uint32_t seed)` | Speech at 24000 Hz, 16 bit, mono. Free it with `UnloadWave`. Seed 0 is the usual reading, other seeds give other readings |
| `float GetWaveLoudness(Wave wave, float seconds)` | How loud the line is at that moment, from 0 to 1. Put it on a mouth |

Everything else is raylib: `ExportWave` saves a line to a file, `SetSoundPitch` makes a mouse or a giant.

Making a line takes a moment, so load the lines of a scene before it starts, or make them on a thread of your own. Call `LoadWaveKanti` from one thread at a time. Blank text gives an empty `Wave` and a warning in the log.

In C++, `KantiRay.hpp` has a `kanti::Speaker` that works on its own thread. See `example/main.cpp`.

One voice, English only. Use gcc, clang or MinGW (w64devkit, which comes with raylib on Windows).

## Test

`RAYLIB=/path/to/raylib sh test/run.sh` speaks 50 sentences with the real raylib and compares every sample.

## More

[Plain C](https://github.com/kantiai/kanti-tts-c) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=raylib&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
