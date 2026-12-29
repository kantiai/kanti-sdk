# Speech Dispatcher Module for Kanti Tiny (`sd_kanti`)

`sd_kanti` is a Speech Dispatcher output module for Linux screen readers such as Orca, Speakup and Emacspeak. It is written in C99 and contains the engine and the voice. Synthesis runs on a worker thread that checks for `STOP` and `PAUSE` every 8 ms (192 samples), so speech stops as soon as you move on.

## Install on Linux

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/speech-dispatcher
sudo make -C languages/speech-dispatcher install
```

Add the module to `/etc/speech-dispatcher/speechd.conf` (or `~/.config/speech-dispatcher/speechd.conf`):

```text
AddModule "kanti" "sd_kanti" "kanti.conf"
DefaultModule kanti
DefaultLanguage en
```

Then restart Speech Dispatcher and test with `spd-say`:

```sh
spd-say -o kanti "Your coffee is ready."
```

## Example (direct SSIP module protocol)

```sh
printf 'INIT\nSPEAK\nYour coffee is ready.\n.\nQUIT\n' | ./languages/speech-dispatcher/sd_kanti
```

## Build from source and test

```sh
make -C languages/speech-dispatcher test
```

## Features

- Full Speech Dispatcher output module protocol (`INIT`, `SPEAK`, `CHAR`, `KEY`, `SOUND_ICON`, `SET`, `AUDIO`, `LOGLEVEL`, `LIST VOICES`, `STOP`, `PAUSE`, `QUIT`).
- Direct audio playback via PipeWire (`pw-cat`), PulseAudio (`paplay`), or ALSA (`aplay`) with immediate `SIGTERM` buffer cancellation on `STOP` and `PAUSE`.
- SSML tag stripping, XML entity unescaping, and `<mark name="..."/>` index mark reporting (`700 INDEX MARK`) for say-all cursor tracking.
- Config file loading (`kanti.conf` passed as `argv[1]`) and rate (`-100..100`) / volume (`-100..100`) control, with bit-exact 24 kHz mono PCM pass-through at default settings (`rate=0`, `volume=100`).

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
