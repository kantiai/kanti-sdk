# Listen, a widget for KDE Plasma 6

Select text in any program, click the speaker in your panel, and hear it.

![The Listen widget reads the selected text](preview.png)

**[Hear the voice](https://kantiai.com/?utm_source=kde&utm_medium=listing)**: type a sentence and listen in your browser.

## Quick start

Download `kanti-listen-1.0.1.plasmoid` from the [latest release](https://github.com/kantiai/kanti-plasma-listen/releases/latest), then:

```sh
kpackagetool6 -t Plasma/Applet -i kanti-listen-1.0.1.plasmoid
```

Right-click the panel, choose **Add or Manage Widgets**, and drag **Listen** to the panel. On Wayland, install `wl-clipboard`. On X11, install `xclip` or `xsel`.

## What it does

- One click reads the selected text. One more click stops.
- A long press, or **Type a text** in its menu, opens a box to write or paste in.
- Reads sentence by sentence, so a long page starts at once.
- Works without the internet. There is no account, and your text stays on your computer.

The voice speaks English and is part of the widget, for 64-bit Intel, AMD and ARM computers. To hear the same voice in Okular, Kate and the screen reader Orca, add [Kanti Tiny for Speech Dispatcher](https://github.com/kantiai/kanti-tts-speechd).

## How it is tested

Each change installs the widget into the current Plasma 6 on Arch Linux, selects text, clicks the widget and records the sound card.

Apache License 2.0. The pronunciations use the CMU Pronouncing Dictionary, see `CMUDICT-LICENSE`.
