# Kanti TTS for Rust

**A small English voice that speaks offline, 254 KB.** Text to speech (TTS) for Rust with the engine and the voice in the crate. No API key, no server and no model to download.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=crates&utm_medium=listing)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=crates&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Install

```sh
cargo add kanti-tts --git https://github.com/kantiai/kanti-tts-rust --tag v1.0.1
```

It needs a C compiler. `kanti-tts` is the safe crate. `kanti-tts-sys` is the `no_std` crate under it.

## Example

```rust
fn main() -> Result<(), kanti_tts::Error> {
    kanti_tts::wav_to_file("Your coffee is ready.", "kanti.wav")
}
```

## Build from source and test

```sh
cargo test --manifest-path languages/rust/Cargo.toml
```

## API

- `kanti_tts::SAMPLE_RATE` is `24000`; `kanti_tts::DEFAULT_SEED` is `0x5EED1234`.
- `kanti_tts::say(text)` / `say_with_seed(text, seed)` returns `Result<Vec<i16>, Error>`.
- `kanti_tts::stream(text, seed, on_samples)` delivers up to 192 samples per callback; return `false` to abort early (`Error::Aborted`).
- `kanti_tts::wav(text)` / `wav_with_seed(text, seed)` returns WAV `Vec<u8>`.
- `kanti_tts::speak(text)` plays speech on a background thread.
- Empty or whitespace-only text returns `Err(Error::EmptyText)`.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
