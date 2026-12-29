# kanti-tts for Rust

The workspace has two crates:

- `kanti-tts-sys` is a `#![no_std]` FFI crate that compiles `engine/kt.c` and `engine/g2p.c`, which hold the engine and the voice in 254 KB.
- `kanti-tts` is the safe `std` crate. It serialises engine calls behind a mutex.

## Install

Add the crate from GitHub. Cargo finds it inside the repository and builds the C sources with your C compiler.

```toml
[dependencies]
kanti-tts = { git = "https://github.com/kantiai/kanti-sdk" }
```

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
