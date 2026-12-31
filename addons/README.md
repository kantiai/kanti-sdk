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

## Add-ons

To use one, open its own repository: it has the download and the steps. Where a repository has tests, they run the real program on each change.

### Editors

| For | Get it | Source |
|---|---|---|
| VS Code, Cursor, Windsurf | [in the VS Code store](https://marketplace.visualstudio.com/items?itemName=kantiai.kanti-tts) | [vscode/](vscode/) |
| IntelliJ IDEA, PyCharm, WebStorm, Android Studio | [kanti-tts-jetbrains](https://github.com/kantiai/kanti-tts-jetbrains) | [jetbrains/](jetbrains/) |
| Neovim and Vim | [kanti-tts.nvim](https://github.com/kantiai/kanti-tts.nvim) | [neovim/](neovim/) |
| Emacs | [kanti-tts.el](https://github.com/kantiai/kanti-tts.el) | [emacs/](emacs/) |
| Sublime Text | [sublime-kanti-tts](https://github.com/kantiai/sublime-kanti-tts) | [sublime/](sublime/) |
| Zed (tasks) | [here](zed/README.md) | [zed/](zed/) |
| Xcode: hear when a build ends | [kanti-tts-xcode](https://github.com/kantiai/kanti-tts-xcode) | [xcode/](xcode/) |
| JupyterLab: read a cell | [kanti-tts-jupyterlab](https://github.com/kantiai/kanti-tts-jupyterlab) | [jupyterlab/](jupyterlab/) |
| Jupyter and IPython: `%%say` | [here](jupyter/README.md) | [jupyter/](jupyter/) |
| zsh, bash, PowerShell: hear when a command ends | [kanti-notify](https://github.com/kantiai/kanti-notify) | [shell/](shell/) |
| tmux: read the selection | [tmux-kanti](https://github.com/kantiai/tmux-kanti) | [shell/tmux/](shell/tmux/) |
| Claude Code, Codex CLI | [here](coding-assistants/README.md) | [coding-assistants/](coding-assistants/) |

### Creative tools

| For | Get it | Source |
|---|---|---|
| Blender: text strips to voice | [kanti-tts-blender](https://github.com/kantiai/kanti-tts-blender) | [blender/](blender/) |
| DaVinci Resolve: markers or subtitles to voice | [kanti-voice-resolve](https://github.com/kantiai/kanti-voice-resolve) | [davinci-resolve/](davinci-resolve/) |
| Audacity | [kanti-tts-apps](https://github.com/kantiai/kanti-tts-apps) | [audacity/](audacity/) |
| REAPER, through ReaPack | [kanti-tts-reaper](https://github.com/kantiai/kanti-tts-reaper) | [reaper/](reaper/) |
| OBS Studio | [kanti-tts-apps](https://github.com/kantiai/kanti-tts-apps) | [obs/](obs/) |
| Max and Max for Live | [kanti-voice-max](https://github.com/kantiai/kanti-voice-max) | [max-for-live/](max-for-live/) |
| TouchDesigner | [kanti-voice-touchdesigner](https://github.com/kantiai/kanti-voice-touchdesigner) | [touchdesigner/](touchdesigner/) |
| Processing | [kanti-tts-processing](https://github.com/kantiai/kanti-tts-processing) | [processing/](processing/) |
| p5.js | [p5.kanti](https://github.com/kantiai/p5.kanti) | [p5js/](p5js/) |
| openFrameworks | [ofxKanti](https://github.com/kantiai/ofxKanti) | [openframeworks/](openframeworks/) |

### Buttons and launchers

| For | Get it | Source |
|---|---|---|
| Elgato Stream Deck | [kanti-voice-stream-deck](https://github.com/kantiai/kanti-voice-stream-deck) | [stream-deck/](stream-deck/) |
| Touch Portal | [kanti-voice-touch-portal](https://github.com/kantiai/kanti-voice-touch-portal) | [touch-portal/](touch-portal/) |
| Bitfocus Companion | [companion-module-kantiai-voice](https://github.com/kantiai/companion-module-kantiai-voice) | [companion/](companion/) |
| Raycast | [raycast-read-aloud](https://github.com/kantiai/raycast-read-aloud) | [raycast/](raycast/) |
| Alfred | [alfred-kanti-tts](https://github.com/kantiai/alfred-kanti-tts) | [alfred/](alfred/) |
| Flow Launcher | [Flow.Launcher.Plugin.KantiVoice](https://github.com/kantiai/Flow.Launcher.Plugin.KantiVoice) | [flow-launcher/](flow-launcher/) |
| Apple Shortcuts | [here](apple-shortcuts/README.md) | [apple-shortcuts/](apple-shortcuts/) |
| AutoHotkey | [kanti-tts-apps](https://github.com/kantiai/kanti-tts-apps) | [autohotkey/](autohotkey/) |

### Reading

| For | Get it | Source |
|---|---|---|
| Firefox and Chrome | [kanti-tts-browser](https://github.com/kantiai/kanti-tts-browser) | [browser-extension/](browser-extension/) |
| Obsidian | [obsidian-kanti-tts](https://github.com/kantiai/obsidian-kanti-tts) | [obsidian/](obsidian/) |
| Kanti Reader for Windows | [kanti-reader-windows](https://github.com/kantiai/kanti-reader-windows) | [windows-reader/](windows-reader/) |
| KDE Plasma 6 | [kanti-plasma-listen](https://github.com/kantiai/kanti-plasma-listen) | [plasma/](plasma/) |
| LibreOffice | [kanti-tts-apps](https://github.com/kantiai/kanti-tts-apps) | [libreoffice/](libreoffice/) |
| Google Docs and Sheets | [here](google-workspace/README.md) | [google-workspace/](google-workspace/) |
| calibre: books to audio | [kanti-tts-apps](https://github.com/kantiai/kanti-tts-apps) | [calibre/](calibre/) |
| Anki | [kanti-tts-anki](https://github.com/kantiai/kanti-tts-anki) | [anki/](anki/) |

### Websites

| For | Get it | Source |
|---|---|---|
| WordPress | [kanti-listen-block](https://github.com/kantiai/kanti-listen-block) | [wordpress/](wordpress/) |
| Drupal | [kanti_listen](https://github.com/kantiai/kanti_listen) | [listen/drupal/](listen/drupal/) |
| Joomla | [joomla-kanti-listen](https://github.com/kantiai/joomla-kanti-listen) | [listen/joomla/](listen/joomla/) |
| Moodle | [moodle-block_kantilisten](https://github.com/kantiai/moodle-block_kantilisten) | [listen/moodle/](listen/moodle/) |

### Automation

| For | Get it | Source |
|---|---|---|
| n8n | [here](n8n/README.md) | [n8n/](n8n/) |
| Node-RED | [here](node-red/README.md) | [node-red/](node-red/) |

## Licence

Apache-2.0. Every package ships `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE`. The parts for Blender, Drupal, Joomla and Moodle are GPL, as those projects ask; the voice inside them stays Apache-2.0.
