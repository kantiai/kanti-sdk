# Alt+Space, type a sentence, hear it

![Flow Launcher with a typed sentence, and what the voice says](preview.png)

A small English voice inside [Flow Launcher](https://www.flowlauncher.com). Good to hear how your own mail sounds before you send it.

**[Hear the voice first](https://kantiai.com/?utm_source=flowlauncher&utm_medium=listing)**: type a sentence and listen in your browser.

## Install

Open Flow Launcher and paste:

```
pm install https://github.com/kantiai/Flow.Launcher.Plugin.KantiVoice/releases/latest/download/Flow.Launcher.Plugin.KantiVoice.zip
```

Then type `say Your coffee is ready.` and press Enter.

| You type | You get |
|---|---|
| `say` and a sentence | The voice says it |
| the same, then the second line | A WAV file on your Desktop, for videos and slides |
| `say` alone | It reads what you copied |
| `say`, then Stop speaking | Silence |

The voice runs on your computer. No account, no key, and your text goes nowhere. Windows 10 and 11, x64. English.

## How it is tested

Every change is typed into the real Flow Launcher on Windows, and the sound card is recorded: [test/in_flow.ps1](test/in_flow.ps1).

## Licence

Code and voice are Apache-2.0. The pronunciation list has its own notice in `CMUDICT-LICENSE`. Made by [Kanti AI](https://kantiai.com/?utm_source=flowlauncher&utm_medium=listing).
