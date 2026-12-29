# Kanti Tiny for Rust

Add the crate from GitHub. It needs Rust 1.77 or later.

```toml
[dependencies]
kanti-tts-embedded = { git = "https://github.com/kantiai/kanti-sdk" }
```

The no_std API takes a CStr and a caller-owned buffer or callback.

```rust
use kanti_tts_embedded::{Voice, Error};
fn hello(pcm: &mut [i16]) -> Result<&[i16], Error> {
    let voice = Voice::default();
    voice.say(c"Hello.", pcm)
}
```

Use Voice { seed: 42 } to override 0x5EED1234. SAMPLE_RATE is 24000.
stream accepts a fallible closure. Return an error instead of panicking.
For speak, implement Sink::write and Sink::play on your player. Run it on a worker.
Error::Empty and Error::Busy distinguish blank and concurrent calls.

| Example | Board connection | Destination |
|---|---|---|
| hello.rs | Your Sink implementation | PCM buffer or audio peripheral |

Build with `cargo build -j1 --release` from the `rust` folder. For cross builds set CC and AR to the target
tools and CFLAGS to CPU, ABI, board defines and C library include flags. Link libc and compiler
builtins in the firmware. Use feature compact for the C3 profile.
