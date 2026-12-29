# kanti-tts-embedded-sys

Raw no_std bindings. Build with `cargo build -j1`. CC, AR and CFLAGS select the target toolchain.
Pass NUL-terminated text, a seed and a valid PCM buffer to kanti_say.
Use kanti-tts-embedded for the safe API and error types. The compact feature selects the C3 profile.
