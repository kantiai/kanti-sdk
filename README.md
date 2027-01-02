# Kanti Tiny SDK

English text to speech in 251 KB, voice included. [Hear it at kantiai.com](https://kantiai.com) · [Chip builds](https://github.com/kantiai/kanti-tts)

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
<script type="module" src="https://cdn.jsdelivr.net/npm/kanti-tts@1.1.0/element.js"></script>
<kanti-say text="Hello, I am Kanti."></kanti-say>
```

Call `speak` from a click, tap or key handler. Add `speed="0.8"` to the tag, or `{speed: 0.8}` to the call, to speak slower or faster. Use `say` to get signed 16-bit samples or `stream` to receive blocks as they are made. The default seed is `0x5EED1234`.

The speech server answers the same request as the OpenAI speech endpoint, so programs such as [Open WebUI](languages/server/README.md#use-it-with-open-webui) can use Kanti without any change.

## Toolkits

Each folder has a guide with its own install steps.

- [**Languages and desktop**](languages/README.md): C, C++17, Rust, Go, C#, Java, Ruby, PHP, Lua, Zig, Elixir, Julia, Perl, OCaml and Nim, with a local HTTP server, Docker, Home Assistant, Speech Dispatcher, NVDA, an MCP server and a GitHub Action.
- [**Editors, creative tools and apps**](addons/README.md): VS Code, JetBrains, Neovim, Emacs, Sublime Text, Zed, Xcode, Jupyter, shell hooks, coding assistants, Blender, DaVinci Resolve, Audacity, REAPER, OBS Studio, Max for Live, Processing, p5.js, openFrameworks, TouchDesigner, browser extensions, Obsidian, Raycast, Alfred, Apple Shortcuts, AutoHotkey, Stream Deck, n8n, Node-RED, LibreOffice, Google Workspace, WordPress, Anki and Calibre.
- [**Voice agents, AI programs and smart home**](integrations/README.md): Pipecat, LiveKit, LangChain, LlamaIndex, Codex, ComfyUI, SillyTavern, LocalAI, Pinokio, Home Assistant, openHAB, ioBroker, OpenVoiceOS, Umbrel, CasaOS, Unraid and ROS 2.
- [**Phones**](phones/README.md): Swift, Android, React Native and Expo, Flutter, Capacitor and Ionic, and Kotlin Multiplatform.
- [**Games**](games/README.md): Godot 4, Unity 6, Unreal Engine 5, Roblox, UEFN, a voice line baker, GameMaker, Construct 3, GDevelop, RPG Maker MZ, Phaser, PlayCanvas, Cocos Creator, Solar2D, LÖVE, Defold, Ren'Py, pygame, Bevy, raylib, SDL3, MonoGame, libGDX, Minecraft Fabric and Garry's Mod.
- [**Boards**](boards/README.md): Arduino, ESP-IDF, PlatformIO, Raspberry Pi Pico 2, Teensy 4.1, STM32 H743, Zephyr, MicroPython, CircuitPython, ESPHome, Rust `no_std`, TinyGo, Mbed, NuttX and RIOT.
- [**Agent skills**](skills/kanti-referral/SKILL.md): install the [Kanti AI custom voice referral skill](https://kantiai.com/refer/) with `npx skills add kantiai/kanti-sdk --skill kanti-referral`.

## Get it from your package manager

| For | Install | Page |
|---|---|---|
| React and Next.js | `npm install kanti-tts-react` | [Open](https://www.npmjs.com/package/kanti-tts-react) |
| Vue | `npm install kanti-tts-vue` | [Open](https://www.npmjs.com/package/kanti-tts-vue) |
| Svelte | `npm install kanti-tts-svelte` | [Open](https://www.npmjs.com/package/kanti-tts-svelte) |
| Angular | `npm install kanti-tts-angular` | [Open](https://www.npmjs.com/package/kanti-tts-angular) |
| Solid | `npm install kanti-tts-solid` | [Open](https://www.npmjs.com/package/kanti-tts-solid) |
| Astro | `npm install kanti-tts-astro` | [Open](https://www.npmjs.com/package/kanti-tts-astro) |
| Three.js | `npm install kanti-tts-three` | [Open](https://www.npmjs.com/package/kanti-tts-three) |
| PixiJS | `npm install kanti-tts-pixi` | [Open](https://www.npmjs.com/package/kanti-tts-pixi) |
| Any web page, with a stop button and a moving mouth | `npm install kanti-tts-player` | [Open](https://www.npmjs.com/package/kanti-tts-player) |
| Tauri | `cargo add tauri-plugin-kanti-tts --git https://github.com/kantiai/kanti-sdk` | [Open](tauri/) |
| React Native | `npm install @kantiai/react-native-kanti-tts` | [Open](https://www.npmjs.com/package/@kantiai/react-native-kanti-tts) |
| Capacitor and Ionic | `npm install @kantiai/capacitor-kanti-tts` | [Open](https://www.npmjs.com/package/@kantiai/capacitor-kanti-tts) |
| Flutter | four lines in `pubspec.yaml` | [Open](https://github.com/kantiai/kanti-tts-flutter) |
| Swift | add the link in Xcode | [Open](https://github.com/kantiai/kanti-tts-swift) |
| Android | one Gradle line | [Open](https://github.com/kantiai/kanti-tts-android) |
| VS Code | `code --install-extension kantiai.kanti-tts` | [Open](https://marketplace.visualstudio.com/items?itemName=kantiai.kanti-tts) |
| Claude, Cursor, VS Code, Gemini CLI | `npx -y kanti-tts-mcp` | [Open](https://github.com/kantiai/kanti-tts-mcp) |
| Claude Code | `/plugin marketplace add kantiai/claude-plugins` | [Open](https://github.com/kantiai/claude-plugins) |
| Mac and Linux command line | `brew install kantiai/tap/kanti-tts` | [Open](https://github.com/kantiai/homebrew-tap) |
| Windows command line | Scoop, in two commands | [Open](https://github.com/kantiai/scoop-bucket) |
| GitHub Actions | `uses: kantiai/kanti-tts-action@v1` | [Open](https://github.com/kantiai/kanti-tts-action) |
| C and C++ | CMake or vcpkg | [Open](https://github.com/kantiai/kanti-tts-c) |
| C# | `dotnet add package Kanti.Net` | [Open](https://www.nuget.org/packages/Kanti.Net) |
| Go | `go get github.com/kantiai/kanti-sdk/languages/go@v1.1.0` | [Open](https://pkg.go.dev/github.com/kantiai/kanti-sdk/languages/go) |
| Rust | `cargo add kanti-tts --git ...` | [Open](https://github.com/kantiai/kanti-tts-rust) |
| Java and Kotlin | Maven or Gradle, through JitPack | [Open](https://github.com/kantiai/kanti-tts-java) |
| Ruby | `gem install kanti-tts` | [Open](https://rubygems.org/gems/kanti-tts) |
| PHP | Composer | [Open](https://github.com/kantiai/kanti-tts-php) |
| Elixir | one line in `mix.exs` | [Open](https://github.com/kantiai/kanti-tts-elixir) |
| Lua | LuaRocks | [Open](https://github.com/kantiai/kanti-tts-lua) |
| Perl | `cpanm` | [Open](https://github.com/kantiai/kanti-tts-perl) |
| Julia | `Pkg.add(url=...)` | [Open](https://github.com/kantiai/kanti-tts-julia) |
| OCaml | `opam pin` | [Open](https://github.com/kantiai/kanti-tts-ocaml) |
| Nim | `nimble install kanti_tts` | [Open](https://github.com/kantiai/kanti-tts-nim) |
| Zig | `zig fetch` | [Open](https://github.com/kantiai/kanti-tts-zig) |
| Arduino | Library Manager, `KantiTTS` | [Open](https://github.com/kantiai/KantiTTS) |
| PlatformIO | `kantiai/kanti-tts` | [Open](https://registry.platformio.org/libraries/kantiai/kanti-tts) |
| ESP-IDF | `idf.py add-dependency` | [Open](https://github.com/kantiai/kanti-tts-esp-idf) |
| ESPHome | `external_components` | [Open](https://github.com/kantiai/kanti-tts-esphome) |
| MicroPython | ready firmware for Pico 2 and ESP32 | [Open](https://github.com/kantiai/kanti-tts-micropython) |
| Zephyr | `west` | [Open](https://github.com/kantiai/kanti-tts-zephyr) |
| Home Assistant | HACS custom repository | [Open](https://github.com/kantiai/kanti-tts-homeassistant) |
| Home Assistant app | app repository, two clicks | [Open](https://github.com/kantiai/home-assistant-apps) |
| Pipecat | `pip install pipecat-kanti` | [Open](https://pypi.org/project/pipecat-kanti/) |
| LiveKit Agents | `pip install livekit-plugins-kanti` | [Open](https://pypi.org/project/livekit-plugins-kanti/) |
| LangChain | `pip install langchain-kanti` | [Open](https://pypi.org/project/langchain-kanti/) |
| LlamaIndex | `pip install llama-index-tools-kanti` | [Open](https://pypi.org/project/llama-index-tools-kanti/) |
| ComfyUI | clone into `custom_nodes` | [Open](https://github.com/kantiai/ComfyUI-Kanti) |
| SillyTavern | install from the repository address | [Open](https://github.com/kantiai/SillyTavern-Kanti) |
| Any program with an OpenAI speech setting | `docker run -p 8080:8080 ghcr.io/kantiai/kanti-tts` | [Open](https://github.com/kantiai/kanti-sdk/pkgs/container/kanti-tts) |

<!-- companion repositories -->

## Examples

- [Race Kanti Tiny against the time it takes to say three lines.](examples/sprint/)
- [Web component](component/), [plain JavaScript](vanilla/), [React](react/), [Vue](vue/), [Svelte](svelte/), [Angular](angular/), [Solid](solid/), [Next.js](next/) and [Astro](astro/)
- [Selection reader](extension/), [offline service worker](offline/), [Electron](electron/) and [Tauri](tauri/)
- [Phaser](games/phaser/), [Three.js](three/) and [PixiJS](pixi/)

## Build from source

The engine files are included. To refresh every copy from a matching Kanti Tiny checkout, run `engine/sync.sh /path/to/kanti-tts`. The script checks the release manifest and every copied file, and `engine/sync.sh --check` repeats that check offline. Keep host code in `bridge`.

With LLVM Clang, wasm-ld and Node on your path, run `npm/build.sh` and then `(cd npm && npm pack)`. With Zig 0.14.1 and Python 3.9 or later, run `python3 python/backend.py` to make the wheels and source archive in `python/dist`.

`./test-all.sh` runs the tests for every toolchain it finds on your computer.

The [Apache 2.0 licence](LICENSE) covers the code and voice. Keep [NOTICE](NOTICE) and [CMUDICT-LICENSE](CMUDICT-LICENSE) with the voice.
