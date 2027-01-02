# Kanti Tiny for JetBrains IDEs

Hear your build, your errors and your text. A small English voice that speaks offline, 254 KB.

![The actions of Kanti Tiny in IntelliJ IDEA](preview.png)

**[Hear it](https://kantiai.com/?utm_source=jetbrains&utm_medium=listing)**: type a sentence and listen in your browser.

The voice runs on your computer. There is no account, no API key and no network request when it speaks.

## Quick start

1. Download `kanti-tts-1.1.0.zip` from the [latest release](https://github.com/kantiai/kanti-tts-jetbrains/releases/latest).
2. In the IDE, open **Settings > Plugins**, click the gear, choose **Install Plugin from Disk...** and pick the file.
3. Select some text and press Ctrl+Alt+Shift+G.

## What it does

| Command | What you hear |
|---|---|
| Read Selection Aloud, Ctrl+Alt+Shift+G | The selected text, or the line you are on. Press the keys again to stop |
| Read Error Line | The worst error or warning on the line |
| Stop Speaking | Nothing, at once |

They are in the **Tools > Kanti Tiny** menu and in the right-click menu of the editor. Give the last two keys of your own in **Settings > Keymap**.

You also hear when a run, a build or a test that took five seconds or more is done, and if it failed. Change the time or turn it off in **Settings > Tools > Kanti Tiny**.

## What it needs

- IntelliJ IDEA, PyCharm, WebStorm, GoLand, CLion, Rider, PhpStorm, RubyMine or another JetBrains IDE, version 2023.2 or newer.
- macOS (Apple silicon and Intel), Windows x64, or Linux (x64 and arm64).

English only. Good for long builds, proofreading and accessibility.

## Tested

Every change runs [inside the real IntelliJ IDEA](.github/workflows/test.yml) on a Linux machine: 50 sentences are compared sample for sample, the shortcut is checked against the IDE's own keymap, and a recording proves that the speech reaches the sound card. The JetBrains Plugin Verifier checks it against 2023.2, 2024.3 and 2026.3.

## Build from source

```sh
JAVA_HOME=/path/to/jdk17 ZIG=/path/to/zig-0.14.1/zig sh native/build.sh
gradle buildPlugin
```

## A voice of your own

Want your own voice in this size? See [kantiai.com/for-products](https://kantiai.com/for-products/?utm_source=jetbrains&utm_medium=listing).

## Licence

Code and voice are Apache-2.0. Keep `LICENSE`, `NOTICE` and `CMUDICT-LICENSE` with copies.
