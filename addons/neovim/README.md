# Kanti Tiny for Neovim and Vim

This plugin gives Neovim (Lua) and Vim (Vimscript) a voice that runs on your computer and needs no API key.

## What it does

- `:KantiRead` (normal or visual range): speaks selected lines, current line, or given text without blocking the editor.
- `:KantiReadError`: speaks the LSP diagnostic at the cursor or the first error in the buffer.
- `:KantiStop`: stops speech immediately.
- Automatic `:make` / quickfix announcements: speaks pass or fail summary and the first error when a build finishes.

## Install

Install the command that makes the speech, then the plugin. For Neovim the plugin has its own repository, [kanti-tts.nvim](https://github.com/kantiai/kanti-tts.nvim):

```sh
npm install -g kanti-tts
```

```lua
{ "kantiai/kanti-tts.nvim", main = "kanti", opts = {} }
```

For Vim, build the command from C instead, because the Vim script needs its `--stdin` option:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
sudo install core/native/build/kanti-tts /usr/local/bin/
```

With vim-plug, use `Plug 'kantiai/kanti-sdk', { 'rtp': 'addons/neovim' }`.

## Example

```lua
local kanti = require("kanti")
kanti.setup({ cli = "kanti-tts", min_build_seconds = 5 })
kanti.speak("Build passed with zero errors.")
kanti.say("Hello from Neovim.", "neovim.wav")
```

## Build from source

```sh
make -C core/native all && lua neovim/test/proof.lua
KANTI_CLI=core/native/build/kanti-tts nvim --headless --clean -l neovim/test/nvim.lua test/sentences.txt test/expected.txt
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
