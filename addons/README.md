# Kanti Tiny for Editors, Creative Tools, and Everyday Apps

These integrations add Kanti Tiny to the editors, creative tools and apps you already use. The engine and its English voice are plain C99 and take 254 KB. They make 24 kHz mono 16-bit PCM offline, with no API key.

Every guide starts from a clone of this repository, and its commands run from this `addons` folder:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
```

## Engine sync

All folders build from the unmodified C99 engine in `engine/`. Sync and verify checksums:

```sh
./engine/sync.sh /path/to/kanti-tts
./engine/sync.sh --check
```

Build the shared WebAssembly and native runtimes. The first line needs LLVM Clang with `wasm-ld`. A built `kanti.wasm` is already in the repository, so you only need it after an engine change.

```sh
./core/wasm/build.sh
make -C core/native test
```

## Included integrations

### IDEs and Editors
- [vscode/](vscode/README.md): VS Code, Cursor, and Windsurf extension (WebAssembly), [in the VS Code store](https://marketplace.visualstudio.com/items?itemName=kantiai.kanti-tts)
- [jetbrains/](jetbrains/README.md): JetBrains plugin for IntelliJ IDEA, PyCharm, WebStorm, and Android Studio (Kotlin, Gradle, JNI)
- [neovim/](neovim/README.md): Neovim (Lua) and Vim (Vimscript) plugin
- [emacs/](emacs/README.md): Emacs Lisp package (`kanti-tts.el`)
- [sublime/](sublime/README.md): Sublime Text plugin
- [zed/](zed/README.md): Zed tasks integration
- [xcode/](xcode/README.md): Xcode Behavior scripts for build and test announcements
- [jupyter/](jupyter/README.md): Jupyter / IPython `%%say` magic and long-cell notifications
- [shell/](shell/README.md): `kanti-notify` for tmux, zsh, bash, and PowerShell

### Coding Assistants
- [coding-assistants/](coding-assistants/README.md): Hooks for Claude Code, OpenAI Codex CLI, and compatible agents

### Creative Tools
- [blender/](blender/README.md): Blender VSE text strip to voice and loudness lip-sync keyframes
- [davinci-resolve/](davinci-resolve/README.md): DaVinci Resolve marker-to-voiceover script
- [audacity/](audacity/README.md): Audacity `mod-script-pipe` generator
- [reaper/](reaper/README.md): REAPER Lua ReaScript voiceover generator
- [obs/](obs/README.md): OBS Studio Lua alert and chat reader
- [max-for-live/](max-for-live/README.md): Ableton Max for Live Node for Max WebAssembly device
- [processing/](processing/README.md): Processing Java/JNI library
- [p5js/](p5js/README.md): p5.js WebAssembly library with `getLevel()` amplitude
- [openframeworks/](openframeworks/README.md): openFrameworks `ofxKanti` C++ addon
- [touchdesigner/](touchdesigner/README.md): TouchDesigner Script CHOP Python component

### Everyday Apps
- [browser-extension/](browser-extension/README.md): Chrome, Edge, and Firefox Manifest V3 extension
- [obsidian/](obsidian/README.md): Obsidian plugin (Desktop and Mobile WebAssembly)
- [raycast/](raycast/README.md): Raycast extension
- [alfred/](alfred/README.md): Alfred workflow
- [apple-shortcuts/](apple-shortcuts/README.md): Apple Shortcuts shell integration for macOS
- [autohotkey/](autohotkey/README.md): AutoHotkey v2 Windows hotkey script
- [stream-deck/](stream-deck/README.md): Elgato Stream Deck SDK v2 plugin
- [n8n/](n8n/README.md): n8n community node (`n8n-nodes-kanti-tts`)
- [node-red/](node-red/README.md): Node-RED node (`node-red-contrib-kanti-tts`)
- [libreoffice/](libreoffice/README.md): LibreOffice `.oxt` UNO extension
- [google-workspace/](google-workspace/README.md): Google Docs and Sheets sidebar add-on
- [wordpress/](wordpress/README.md): WordPress Gutenberg "Listen to this post" block
- [anki/](anki/README.md): Anki `.ankiaddon` card audio generator
- [calibre/](calibre/README.md): Calibre ebook-to-WAV plugin

## Licence

Apache-2.0. Every package ships `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE`.
