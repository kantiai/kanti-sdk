# kanti-tts for Ruby

This gem is a C extension that contains the Kanti Tiny engine and voice (254 KB). It releases the GVL while it speaks, so background threads keep running.

## Install

Build the gem from a clone and install it:

```sh
git clone https://github.com/kantiai/kanti-sdk
make -C kanti-sdk/languages/ruby gem
gem install --local kanti-sdk/languages/ruby/kanti-tts-1.0.0.gem
```

With Bundler, add this line to your `Gemfile`:

```ruby
gem "kanti-tts", git: "https://github.com/kantiai/kanti-sdk", glob: "languages/ruby/*.gemspec"
```

## Example

```ruby
require "kanti_tts"

KantiTts.wav_to_file("Your coffee is ready.", "kanti.wav")
```

## Build from source and test

```sh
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
