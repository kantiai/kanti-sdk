# Kanti Tiny for Neovim and Vim

This plugin gives Neovim (Lua) and Vim (Vimscript) a voice that runs on your computer and needs no API key.

## What it does

- `:KantiRead` (normal or visual range): speaks selected lines, current line, or given text without blocking the editor.
- `:KantiReadError`: speaks the LSP diagnostic at the cursor or the first error in the buffer.
- `:KantiStop`: stops speech immediately.
- Automatic `:make` / quickfix announcements: speaks pass or fail summary and the first error when a build finishes.

## Install

Build the command line voice and put it on your `PATH`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
sudo install core/native/build/kanti-tts /usr/local/bin/
```

The plugin is a folder inside this repository. With lazy.nvim, add that folder to the runtime path:

```lua
{
  "kantiai/kanti-sdk",
  config = function(plugin)
    vim.opt.rtp:append(plugin.dir .. "/addons/neovim")
    require("kanti").setup({ cli = "kanti-tts", min_build_seconds = 5 })
    vim.cmd("runtime! plugin/kanti.lua")
  end,
}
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
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
