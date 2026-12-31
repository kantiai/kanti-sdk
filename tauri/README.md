# Your Tauri app speaks

![A face says a line, next to the code app.kanti().speak(...)](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/tauri/picture.svg)

"Your tea is ready." "The build failed." "Three new orders." One line of Rust or JavaScript says it out loud, even while the window is hidden. **[Hear the voice](https://kantiai.com/?utm_source=npm_tauri&utm_medium=listing)**: type a line and listen.

- **The same voice on Mac, Windows and Linux.** The voices of the operating systems differ on every computer.
- **Offline.** The voice is part of your app. Voice and engine are 254 KB. No server, no API key, no bill per word.
- **No click needed.** A web page may only play sound after a click. This sound comes from Rust.

## Start

In `src-tauri`:

```sh
cargo add tauri-plugin-kanti-tts --git https://github.com/kantiai/kanti-sdk
```

```rust
use tauri_plugin_kanti_tts::KantiExt;

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_kanti_tts::init())
        .setup(|app| {
            app.kanti().speak("Your app is ready.");
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running the app");
}
```

Start the app and it talks. `app.kanti()` works on the app, on an `AppHandle` and on a window.

## From JavaScript

```sh
npm install tauri-plugin-kanti-tts-api
```

Allow it in `src-tauri/capabilities/default.json`:

```json
"permissions": ["core:default", "kanti-tts:default"]
```

```js
import { speak, stop } from "tauri-plugin-kanti-tts-api"

await speak("Three new orders.")
```

## All of it

| Rust | JavaScript | What it does |
|---|---|---|
| `app.kanti().speak(text)` | `speak(text, seed?)` | Says it. A line that is still playing stops first. The result is `true` when it was heard to the end, `false` when it was stopped |
| `app.kanti().stop()` | `stop()` | Stops at once |
| `app.kanti().set_volume(0.5)` | `setVolume(0.5)` | 0 is silent, 1 is normal. It also changes the line that is playing |
| `app.kanti().wav(text, None)` | `wav(text, seed?)` | The bytes of a WAV file, 24 kHz mono, without playing it |

In Rust, `speak` returns at once. Await what it gives you when you want to know the end of the line.

## Good to know

- English only.
- Linux needs the ALSA headers to build: `sudo apt install libasound2-dev`.
- The same text and seed give the same samples on every computer.
- Run [the example](https://github.com/kantiai/kanti-sdk/tree/main/tauri/example), a kitchen timer that speaks while its window is hidden: `npm install && npm start`.
- A face that moves its mouth in the page: use [kanti-tts-player](https://www.npmjs.com/package/kanti-tts-player) in the webview.

## More

- The same voice for [web pages](https://www.npmjs.com/package/kanti-tts-player), [React](https://www.npmjs.com/package/kanti-tts-react), [Vue](https://www.npmjs.com/package/kanti-tts-vue), [Svelte](https://www.npmjs.com/package/kanti-tts-svelte), phones, games, chips and 20 programming languages: [kanti-sdk](https://github.com/kantiai/kanti-sdk).
- A voice made for your product: [kantiai.com](https://kantiai.com/for-products/?utm_source=npm_tauri&utm_medium=listing).

Apache-2.0. The notices of the voice are in [NOTICE](https://github.com/kantiai/kanti-sdk/blob/main/languages/rust/kanti-tts/NOTICE).
