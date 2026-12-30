# Kanti Tiny SDK

English text to speech in 254 KB, voice included. [Hear it at kantiai.com](https://kantiai.com) · [Chip builds](https://github.com/kantiai/kanti-tts)

Kanti Tiny turns English text into 24 kHz mono speech on your device. It needs no server and no API key, and it downloads nothing while it runs. Every toolkit in this repository builds from the same C99 source. The JavaScript package includes WebAssembly and a worker, and the Python wheel includes the native library.

| Start here | Install | First command |
|---|---|---|
| [JavaScript](npm/) | `npm install kanti-tts` | `npx kanti-tts "Hello there." out.wav` |
| [Python](python/) | `python -m pip install kanti-tts` | `python -m kanti_tts "Hello there." out.wav` |
| [C library](languages/c/) | `make -C languages/c install` | `kanti_wav_to_file("Hello there.", 0, "out.wav")` |
| [Speech server](languages/server/) | `make -C languages/server` | `./languages/server/kanti-server --port 18080` |

The C library and the speech server build from a clone:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk
```

## Put speech on a page

```html
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.0.0/element.js"></script>
<kanti-say text="Hello, I am Kanti."></kanti-say>
```

Call `speak` from a click, tap or key handler. Use `say` to get signed 16-bit samples or `stream` to receive blocks as they are made. The default seed is `0x5EED1234`.

The speech server answers the same request as the OpenAI speech endpoint, so programs such as [Open WebUI](languages/server/README.md#use-it-with-open-webui) can use Kanti without any change.

## Toolkits

Each folder has a guide with its own install steps.

- [**Languages and desktop**](languages/README.md): C, C++17, Rust, Go, C#, Java, Ruby, PHP, Lua, Zig, Elixir, Julia, Perl, OCaml and Nim, with a local HTTP server, Docker, Home Assistant, Speech Dispatcher, NVDA, an MCP server and a GitHub Action.
- [**Editors, creative tools and apps**](addons/README.md): VS Code, JetBrains, Neovim, Emacs, Sublime Text, Zed, Xcode, Jupyter, shell hooks, coding assistants, Blender, DaVinci Resolve, Audacity, REAPER, OBS Studio, Max for Live, Processing, p5.js, openFrameworks, TouchDesigner, browser extensions, Obsidian, Raycast, Alfred, Apple Shortcuts, AutoHotkey, Stream Deck, n8n, Node-RED, LibreOffice, Google Workspace, WordPress, Anki and Calibre.
- [**Phones**](phones/README.md): Swift, Android, React Native and Expo, Flutter, Capacitor and Ionic, and Kotlin Multiplatform.
- [**Games**](games/README.md): Godot 4, Unity 6, Unreal Engine 5, Roblox, UEFN, a voice line baker, GameMaker, Construct 3, GDevelop, RPG Maker MZ, Phaser, PlayCanvas, Cocos Creator, Solar2D, LÖVE, Defold, Ren'Py, pygame, Bevy, raylib, SDL3, MonoGame, libGDX, Minecraft Fabric and Garry's Mod.
- [**Boards**](boards/README.md): Arduino, ESP-IDF, PlatformIO, Raspberry Pi Pico 2, Teensy 4.1, STM32 H743, Zephyr, MicroPython, CircuitPython, ESPHome, Rust `no_std`, TinyGo, Mbed, NuttX and RIOT.

<!-- companion repositories -->

## Examples

- [Race Kanti Tiny against the time it takes to say three lines.](examples/sprint/)
- [Web component](component/), [plain JavaScript](vanilla/), [React](react/), [Vue](vue/), [Svelte](svelte/), [Angular](angular/), [Solid](solid/), [Next.js](next/) and [Astro](astro/)
- [Selection reader](extension/), [offline service worker](offline/), [Electron](electron/) and [Tauri](tauri/)
- [Phaser](phaser/), [Three.js](three/) and [PixiJS](pixi/)

## Build from source

The engine files are included. To refresh every copy from a matching Kanti Tiny checkout, run `engine/sync.sh /path/to/kanti-tts`. The script checks the release manifest and every copied file, and `engine/sync.sh --check` repeats that check offline. Keep host code in `bridge`.

With LLVM Clang, wasm-ld and Node on your path, run `npm/build.sh` and then `(cd npm && npm pack)`. With Zig 0.14.1 and Python 3.9 or later, run `python3 python/backend.py` to make the wheels and source archive in `python/dist`.

`./test-all.sh` runs the tests for every toolchain it finds on your computer.

The [Apache 2.0 licence](LICENSE) covers the code and voice. Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with the voice.
