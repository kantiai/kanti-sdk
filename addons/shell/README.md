# kanti-notify

You start a long command and look away. Your terminal tells you, out loud: "cargo finished in 2 minutes 14 seconds."

![A terminal: the build ends and the voice says so](preview.png)

For zsh (Oh My Zsh too), bash and PowerShell. A small English voice, 254 KB, on your computer. No account and no network request when it speaks.

**[Hear it first](https://kantiai.com/?utm_source=ohmyzsh&utm_medium=listing)**: type a sentence and listen in your browser.

## Install

**Oh My Zsh**

```sh
git clone --depth 1 https://github.com/kantiai/kanti-notify ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/kanti-notify
omz plugin enable kanti-notify
```

**Plain zsh**

```sh
git clone --depth 1 https://github.com/kantiai/kanti-notify ~/.kanti-notify
echo 'source ~/.kanti-notify/kanti-notify.plugin.zsh' >> ~/.zshrc && exec zsh
```

**bash**

```sh
git clone --depth 1 https://github.com/kantiai/kanti-notify ~/.kanti-notify
echo 'source ~/.kanti-notify/bash/kanti-notify.bash' >> ~/.bashrc && exec bash
```

**PowerShell on Windows**

```powershell
git clone --depth 1 https://github.com/kantiai/kanti-notify $HOME\kanti-notify
Import-Module $HOME\kanti-notify\powershell\KantiNotify.psd1
Invoke-KantiNotify { npm test } -Label "Tests"
```

zinit, antidote and zplug take `kantiai/kanti-notify`.

Try it: `sleep 11`. The voice program for macOS, Linux and Windows is in the repository.

## Say more

```sh
kanti-notify "Your coffee is ready."
kanti-notify -- make test        # speaks however short it was, and keeps the exit code
git log -1 --format=%s | kanti-notify --stdin
kanti-notify --stop
```

## Settings

Put these before the plugin loads:

```sh
KANTI_NOTIFY_MIN_SECONDS=10                 # speak only when a command took this long
KANTI_NOTIFY_IGNORE="vim less ssh top"      # commands that stay silent
```

tmux user? See [tmux-kanti](https://github.com/kantiai/tmux-kanti). English only. On Linux it plays through `paplay`, `pw-play`, `aplay` or `ffplay`.

## Tested

[Every change runs](.github/workflows/test.yml) in the real Oh My Zsh, zsh and bash on Linux and macOS, and in PowerShell on Windows. 50 sentences are compared sample for sample.

## Licence

Apache-2.0. The voice comes from the [Kanti SDK](https://github.com/kantiai/kanti-sdk), with `NOTICE` and `CMUDICT-LICENSE`.
