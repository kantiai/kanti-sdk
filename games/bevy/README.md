# Your Bevy NPC can talk

Spawn `Say` on an entity and it speaks. The voice is made on the player's computer, offline, by a crate that carries its own small English voice: 254 KB, no API key, no model to download.

![A captain drawn in Bevy, his mouth open, saying: Welcome aboard. The ferry leaves at six.](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=bevy&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

```sh
cargo add bevy
cargo add bevy_kanti_tts --git https://github.com/kantiai/bevy_kanti_tts --tag v1.1.0
```

```rust
use bevy::prelude::*;
use bevy_kanti_tts::prelude::*;

fn main() {
    App::new()
        .add_plugins((DefaultPlugins, KantiPlugin))
        .add_systems(Startup, |mut commands: Commands| {
            commands.spawn(Say::new("The ferry leaves at six."));
        })
        .run();
}
```

You need a C compiler (Visual Studio, GCC or Clang), because the voice engine is plain C. On Linux, Bevy itself needs [a few system packages](https://github.com/bevyengine/bevy/blob/main/docs/linux_dependencies.md).

## Move the mouth

`Say` adds a `Loudness` component to the same entity. It runs from 0 to 1 while the line plays.

```rust
fn jaw(captain: Single<&Loudness>, mut mouth: Single<&mut Transform, With<Mouth>>) {
    mouth.scale.y = 0.1 + captain.0;
}
```

The character in the picture is [`examples/captain.rs`](examples/captain.rs). Clone this repository and run `cargo run --example captain`.

## The rest of it

| You want to | Do this |
|---|---|
| Say something else | Insert a new `Say`. The old line stops |
| Stop | Remove `Say` |
| Know when a line ends | `.observe(\|_: On<Spoken>, ...\| ...)` on the entity |
| Catch a blank line | `On<SayFailed>`, with the reason in `error` |
| Set volume, speed or spatial sound | Add Bevy's own `PlaybackSettings` next to `Say` |
| Pause a line | Use the `AudioSink` or `SpatialAudioSink` Bevy puts on the entity |
| Give a line another reading | `Say::new("...").with_seed(7)` |

The voice works on its own thread, so your frames keep running. On a machine without a sound card the line runs on game time, and `Loudness` and `Spoken` still work.

One voice, English only. Desktop: Windows, macOS and Linux.

| Bevy | bevy_kanti_tts |
|---|---|
| 0.20 | 1.0 |

## Test

`cargo test` runs a real Bevy app with Bevy's audio, muted. It speaks 50 sentences and compares every sample, plays one line to its end, cuts one short and tries a blank one.

## More

[Rust without Bevy](https://github.com/kantiai/kanti-tts-rust) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=bevy&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep [LICENSE](LICENSE), [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with your copy.
