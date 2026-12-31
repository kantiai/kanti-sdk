@defgroup pkg_kanti_tts   Kanti text to speech
@ingroup  pkg
@brief    A small English text to speech engine with the voice included
@see      https://github.com/kantiai/KantiTTS

# Introduction

Kanti TTS speaks English text on the board itself. The engine and the voice are part of the library,
so it needs no network and no files. It makes 24 kHz mono 16-bit samples.

# Usage

Add `USEPKG += kanti-tts` to the Makefile of the application.

```c
#include "kanti.h"

static int play(const int16_t *samples, size_t count, void *arg)
{
    /* up to 192 samples: hand them to the audio driver, return 0 to continue */
    return 0;
}

kanti_result res = kanti_stream("The kettle is ready.", KANTI_SEED, play, NULL);
```

# Memory

About 340 KB of flash, 270 KB of RAM and a 12 KB stack for the thread that calls it.

# License

Apache-2.0
