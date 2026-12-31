# kanti-tts for Ruby

**A small English voice that speaks offline, 254 KB.** Text to speech (TTS) for Ruby with the engine and the voice inside the gem. No server, no API key, and no download while it runs.

[Hear it at kantiai.com](https://kantiai.com/?utm_source=rubygems.org&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

This gem is a C extension that contains the Kanti Tiny engine and voice (254 KB). It releases the GVL while it speaks, so background threads keep running.

## Install

```sh
gem install kanti-tts
```

Or add it to your `Gemfile`:

```ruby
gem "kanti-tts"
```

The gem compiles its C source while it installs, so it needs a C compiler and the Ruby headers.

## Example

```ruby
require "kanti_tts"

KantiTts.wav_to_file("Your coffee is ready.", "kanti.wav") # write a 24 kHz WAV
KantiTts.speak("Your coffee is ready.").join              # say it out loud
```

## Build from source and test

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
make -C languages/ruby test
```

## API

- `KantiTts::SAMPLE_RATE` is `24000`; `KantiTts::DEFAULT_SEED` is `0x5EED1234`.
- `KantiTts.say(text, seed: DEFAULT_SEED)` returns an Array of signed 16-bit PCM samples.
- `KantiTts.say_pcm(text, seed: DEFAULT_SEED)` returns raw little-endian 16-bit PCM bytes.
- `KantiTts.wav(text, seed: DEFAULT_SEED)` returns WAV bytes.
- `KantiTts.stream(text, seed: DEFAULT_SEED) { |chunk| ... }` yields up to 192 samples per chunk; return `false` to stop early.
- `KantiTts.speak(text, seed: DEFAULT_SEED)` plays audio on a background thread.
- Empty or whitespace-only text raises `KantiTts::EmptyTextError`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
