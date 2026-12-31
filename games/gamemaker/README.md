# Your GameMaker characters can talk

`kt_speak("The ferry leaves at six.")` and the voice comes out. It is made in the player's browser, offline: 254 KB of voice and engine, no recordings, no API key.

![A game character with the line: The ferry leaves at six. Next to him the code that makes him say it](preview.png)

**[Hear it now](https://kantiai.com/?utm_source=gamemaker&utm_medium=listing)**: type a sentence and listen in your browser.

This extension is for the **HTML5 target**. For Windows, macOS and consoles, bake your lines to WAV files with the free [Voice Line Baker](https://github.com/kantiai/kanti-tts-baker) and play them with `audio_play_sound`.

## Start

1. [Download this repository](https://github.com/kantiai/kanti-tts-gamemaker/archive/refs/heads/main.zip) and unpack it.
2. In GameMaker, right-click the Asset Browser, choose **Add Existing** and pick `KantiTiny.yy`.
3. Set the target to **HTML5** and use it:

```gml
// Global Left Pressed
kt_speak("The ferry leaves at six.");

// Step
image_yscale = 0.1 + kt_loudness();
```

## All functions

| Function | What it does |
|---|---|
| `kt_speak(text)` | Says a line of English text. A new line replaces the old one |
| `kt_stop()` | Stops the line at once |
| `kt_speaking()` | 1 until the line has ended, then 0 |
| `kt_loudness()` | How loud the voice is right now, from 0 to 1. Put it on a mouth |
| `kt_volume(volume)` | From 0 to 1, also while the voice speaks |
| `kt_last_error()` | Why the last line was not spoken, or an empty string |

Browsers allow sound only after a click, a touch or a key, so start the first line from one of those. One voice, English only.

## Test

`test/run.sh` speaks 50 sentences in Chromium with the script of this extension and compares every sample.

## More

[Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=gamemaker&utm_medium=listing)

Free for commercial games. Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
