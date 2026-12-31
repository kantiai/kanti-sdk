# Kanti TTS for embedded Rust

**Your board can talk, in `no_std` Rust.** Text to speech (TTS) on the chip itself: the engine and a small English voice are in the crate. No network, no SD card, no allocator.

[![Type a sentence and hear it made in your browser](https://raw.githubusercontent.com/kantiai/kanti-tts/main/assets/card.png)](https://kantiai.com/?utm_source=crates&utm_medium=embedded)

[Hear it at kantiai.com](https://kantiai.com/?utm_source=crates&utm_medium=embedded) · [All toolkits](https://github.com/kantiai/kanti-sdk) · [A voice of your own](https://kantiai.com/for-products/)

## Install

```sh
cargo add kanti-tts-embedded --git https://github.com/kantiai/kanti-sdk
```

The engine is C, so the build needs a C compiler for your target: `arm-none-eabi-gcc` for Cortex-M, or `clang` with

```sh
export CC_thumbv8m_main_none_eabihf=clang AR_thumbv8m_main_none_eabihf=llvm-ar
```

## Speak

```rust
use kanti_tts_embedded::{Error, Voice};

fn kettle(pcm: &mut [i16]) -> Result<&[i16], Error> {
    Voice::default().say(c"The kettle is ready.", pcm) // 24 kHz mono: two seconds are 48000 samples
}
```

Or play while it is made, up to 192 samples (8 ms) at a time:

```rust
Voice::default().stream(c"The kettle is ready.", |block| i2s.write(block))?;
```

- `Voice { seed: 42 }` picks another seed than the reference.
- `speak` takes your player: implement `Sink::write` and `Sink::play`.
- `Error::Empty`, `Error::NoSpace`, `Error::NoSpeech`, `Error::Busy`, `Error::Sink`.

## Chips

About 340 KB of flash, 266 KB of RAM and a 12 KB stack. That fits a Pico 2, an STM32H7 or a Teensy 4.1. The feature `compact` needs 162 KB of RAM and 480 KB of flash instead.

## Test

`boards/rust/test/qemu/run.sh` speaks 50 sentences on an emulated Cortex-M7 and compares every sample with the reference: 50 of 50 match.

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with your copy.
