# Voice Line Baker

Paste a script, press one button, download one WAV per line. It runs in your browser, offline, and nothing is uploaded.

![A script with three lines, and a captain who says one of them](preview.png)

**[Open it](https://kantiai.github.io/kanti-tts-baker/)**, or [download index.html](https://github.com/kantiai/kanti-tts-baker/archive/refs/heads/main.zip) and use it without the internet.

## What you get

- One WAV per line, numbered and named by character: `kt_0001_Mira.wav`. Mono, 16 bit, 24000 Hz.
- The same loudness on every line, so nobody whispers and nobody shouts.
- A mouth track: a level from 0 to 255 for every 40 ms, in `lines.json`.
- Ready players for Roblox (Luau) and Fortnite islands (Verse).

Write one line per row, `Mira: Captain, the light is out.`, or drop a CSV file with the columns `character,text`. Change a line, bake again, and the names stay the same.

Use the files in any engine: Godot, Unity, Unreal, GameMaker, or a video. Free for commercial games. One English voice for all characters.

## From the command line

With Node 22, in a copy of the [SDK](https://github.com/kantiai/kanti-sdk):

```sh
games/baker/kanti-lines script.csv out/
```

## More

[Voices inside your game, without files](https://github.com/kantiai/kanti-sdk/tree/main/games) · [Hear the voice](https://kantiai.com/?utm_source=baker&utm_medium=listing) · [A voice of your own](https://kantiai.com/for-products/?utm_source=baker&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your copy.
