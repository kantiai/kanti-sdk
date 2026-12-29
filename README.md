# Kanti Tiny for the web, Python and C

Text to speech in 254 KB, voice included. [Hear it at kantiai.com](https://kantiai.com) · [Chip builds](https://github.com/kantiai/kanti-tts)

Kanti Tiny turns English text into 24 kHz mono speech on your device. The JavaScript package includes WebAssembly and a worker. The Python wheel includes the native library. Both use the same C99 source.

| Start here | Install | First command |
|---|---|---|
| [JavaScript](npm/) | `npm install kanti-tts` | `npx kanti-tts "Hello there." out.wav` |
| [Python](python/) | `python -m pip install kanti-tts` | `python -m kanti_tts "Hello there." out.wav` |
| [C library](languages/c/) | `make -C languages/c install` | `kanti_wav_to_file("Hello there.", 0, "out.wav")` |
| [Speech server](languages/server/) | `make -C languages/server` | `./languages/server/kanti-server --port 18080` |

## Put speech on a page

```html
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.0.0/element.js"></script>
<kanti-say text="Hello, I am Kanti."></kanti-say>
```

Call `speak` from a click, tap or key handler. Use `say` to get signed 16-bit samples or `stream` to receive blocks as they are made. The default seed is `0x5EED1234`.

The speech server answers the same request as the OpenAI speech endpoint, so programs such as [Open WebUI](languages/server/README.md#use-it-with-open-webui) can use Kanti without any change.

## Examples

- [Web component](component/), [plain JavaScript](vanilla/), [React](react/), [Vue](vue/), [Svelte](svelte/), [Angular](angular/), [Solid](solid/), [Next.js](next/) and [Astro](astro/)
- [Selection reader](extension/), [offline service worker](offline/), [Electron](electron/) and [Tauri](tauri/)
- [Phaser](phaser/), [Three.js](three/) and [PixiJS](pixi/)

## Build from source

The engine files are included. To refresh them from a matching Kanti Tiny checkout, run `engine/sync.sh /path/to/kanti-tts`. The script checks the release manifest and every copied file. Keep host code in `bridge`.

With LLVM Clang, wasm-ld and Node on your path, run `npm/build.sh` and then `(cd npm && npm pack)`. With Zig 0.14.1 and Python 3.9 or later, run `python3 python/backend.py` to make the wheels and source archive in `python/dist`.

The [Apache 2.0 licence](LICENSE) covers the code and voice. Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with the voice.
