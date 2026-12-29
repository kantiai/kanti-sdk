# Kanti Tiny for tmux, zsh, bash, and PowerShell

`kanti-notify` tells you aloud when a long terminal command or a background tmux pane is done. It works offline and needs no API key.

## Install

Build the command line voice and put both programs on your `PATH`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
sudo install core/native/build/kanti-tts shell/kanti-notify /usr/local/bin/
```

Then load the hook for your shell:

- **zsh**: `source /path/to/kanti-sdk/addons/shell/zsh/kanti-notify.zsh`
- **bash**: `source /path/to/kanti-sdk/addons/shell/bash/kanti-notify.bash`
- **tmux**: `run-shell /path/to/kanti-sdk/addons/shell/tmux/kanti-tmux.tmux`
- **PowerShell**: `Import-Module /path/to/kanti-sdk/addons/shell/powershell/KantiNotify.psd1`

## Example

```sh
./shell/kanti-notify -- make test
./shell/kanti-notify "Deployment bundle verified."
./shell/kanti-notify --cmd pytest --status 1 --duration 18
```

## Build from source

```sh
make -C core/native cli && ./shell/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
