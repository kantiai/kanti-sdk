# Kanti Tiny for Bevy

Run `sh native/objects.sh` in the `games` folder. Then add `kanti-tts-bevy = { path = "/path/to/kanti-sdk/games/bevy" }` to your dependencies. The crate is called `kanti_tts` in code. Enable the wav feature in Bevy 0.17. Copy example/guide.rs for playback. Read guide.mouth for the jaw scale.

```rust
let pending = kanti_tts::speak("The ferry leaves at six.");
// Poll once per frame.
if let Ok(Ok(clip)) = pending.try_recv() {
    commands.spawn(AudioPlayer::new(audio.add(AudioSource {bytes:clip.wav.into()})));
}
```

say returns a receiver of PCM16 samples. stream sends successive blocks. speak prepares WAV and mouth levels on a worker for the Bevy audio system. Use the _seeded variants to override 0x5EED1234. Empty input sends Error::Text. SAMPLE_RATE is 24000.
