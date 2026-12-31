# Kanti TTS for RIOT

**Your RIOT node can talk.** Text to speech (TTS) on the board itself: the engine and a small English voice are in the library. No network and no files.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=riot&utm_medium=listing)

In the Makefile of your application:

```make
EXTERNAL_PKG_DIRS += /path/to/kanti-sdk/boards/riot/pkg
USEPKG += kanti-tts
CFLAGS += -DTHREAD_STACKSIZE_MAIN=16384
```

```c
#include "kanti.h"

static int16_t pcm[48000];

int announce(void) {
    return kanti_say("Hello.", KANTI_SEED, pcm, 48000).status;
}
```

It needs about 340 KB of flash, 270 KB of RAM and a 12 KB stack for the thread that calls it. That fits a Pico 2 (`rpi-pico-2-arm`) and a NUCLEO-H723ZG.

`tests/pkg/kanti-tts` is the test for RIOT's own tree: copy `pkg` and `tests` into a RIOT checkout and run `BOARD=native64 make all test` there. `kanti_tts` and `example` are the same voice as a plain external module.
