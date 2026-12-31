# Kanti TTS for Apache NuttX

**`say` for NuttX.** Text to speech (TTS) on the board itself: the engine and a small English voice are in the library. No network and no files.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=nuttx&utm_medium=listing)

Copy this folder into your NuttX apps tree and turn it on:

```sh
git clone https://github.com/kantiai/kanti-sdk
cp -R kanti-sdk/boards/nuttx apps/audioutils/kantitts
cd nuttx
kconfig-tweak --enable CONFIG_AUDIOUTILS_KANTITTS
make olddefconfig
make
```

In NSH:

```
nsh> say /mnt/hello.wav "The kettle is ready."
33792 samples
```

Play the file with `nxplayer`, or call the voice from your own program:

```c
#include "kanti.h"

static int16_t pcm[48000];

int announce(void)
{
  return kanti_say("Hello.", KANTI_SEED, pcm, 48000).status;
}
```

It needs about 340 KB of flash, 270 KB of RAM and a 12 KB stack for the task that calls it.

Tested in the NuttX simulator (`sim:nsh`): 50 of 50 reference sentences match, sample for sample. `boards/test/nuttx_sim.py path/to/nuttx` repeats the test on a simulator build with `CONFIG_FS_HOSTFS` and `CONFIG_SIM_HOSTFS`.
