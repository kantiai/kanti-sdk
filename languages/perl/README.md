# kanti-tts for Perl (Kanti::TTS)

`Kanti::TTS` is an XS module over `libkanti`. The build links the engine and the voice (254 KB) into the module.

## Install

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/c
cd languages/perl
perl Makefile.PL
make
make test
make install
```

Pass `INSTALL_BASE=$HOME/perl5` to `Makefile.PL` to install into your home folder.

## Example

```perl
use Kanti::TTS qw(wav_to_file);
wav_to_file("Your coffee is ready.", "kanti.wav");
```

## Build from source and test

```sh
make -C languages/c
cd languages/perl && perl Makefile.PL && make && make test
```

## API

- `SAMPLE_RATE` is `24000`; `DEFAULT_SEED` is `0x5EED1234`.
- `say_pcm($text [, $seed])` returns raw little-endian 16-bit PCM bytes.
- `say($text [, $seed])` returns a list of signed 16-bit sample integers.
- `stream($text, $coderef [, $seed])` calls `$coderef->($chunk_bytes, $count)` per chunk; return `0` to abort early.
- `wav($text [, $seed])` returns WAV bytes.
- `wav_to_file($text, $path [, $seed])` writes a WAV file atomically.
- Empty or whitespace-only text croaks with an error.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
