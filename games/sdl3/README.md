# Speech for SDL3 in one call

`Kanti_Say(voice, "Welcome aboard.", 0)` puts a spoken line into an `SDL_AudioStream`. One header, one C file, 254 KB, offline, no API key.

![A captain drawn in SDL3 with the line: Welcome aboard. The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=sdl3&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

```sh
git clone https://github.com/kantiai/sdl3-kanti
cd sdl3-kanti
cc example/hello.c kanti/kanti.c $(pkg-config --cflags --libs sdl3) -lm -o hello
./hello "The ferry leaves at six."
```

In your own program, copy `kanti_sdl3.h` and the `kanti` folder next to your code:

```c
#include "kanti_sdl3.h"

int main(int argc, char *argv[])
{
    SDL_Init(SDL_INIT_AUDIO);
    SDL_AudioStream *voice = Kanti_OpenVoice();
    Kanti_Say(voice, "Welcome aboard.", 0);
    while (SDL_GetAudioStreamQueued(voice) > 0) SDL_Delay(20);
    SDL_Delay(200);
    SDL_Quit();
    return 0;
}
```

## What you get

| Name | What it does |
|---|---|
| `Kanti_OpenVoice()` | Opens the speakers and gives you the stream |
| `Kanti_Say(stream, text, seed)` | Says a line. Sound starts while the rest is still being made. False on failure, with the reason in `SDL_GetError` |
| `Kanti_Spec` | The format of the voice: 24000 Hz, 16 bit, mono. Use it as the source format of a stream you open yourself |

Everything else is SDL: `SDL_ClearAudioStream` stops a line, `SDL_SetAudioStreamGain` sets the volume, and `SDL_GetAudioStreamQueued` tells you when it has ended.

`Kanti_Say` returns when the line is made. In a game, call it from a worker thread, one line at a time. In C++ that is done for you: `KantiSDL.hpp` has a `kanti::Speaker` with a worker, `stop` and a loudness for the mouth. `example/captain.cpp` is a whole talking character.

One voice, English only. Use gcc, clang or MinGW.

## Test

`sh test/run.sh` speaks 50 sentences through real SDL3 streams and compares every sample.

## More

[raylib](https://github.com/kantiai/raylib-kanti) · [Plain C](https://github.com/kantiai/kanti-tts-c) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=sdl3&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
