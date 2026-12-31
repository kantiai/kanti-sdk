# Talking NPCs for Garry's Mod

Write a script, get an addon with one voice file per line and a mouth level in Lua. No recording and no API key.

![An NPC with the line: The ferry leaves at six. Next to him the Lua code that makes him say it](preview.png)

**[Hear the voice](https://kantiai.com/?utm_source=gmod&utm_medium=listing)**: type a sentence and listen in your browser.

## Try the example

1. [Download this repository](https://github.com/kantiai/kanti-tts-gmod/archive/refs/heads/main.zip) and copy the folder `addon` to `garrysmod/addons/kanti`.
2. Copy `example/guide.lua` to `garrysmod/addons/kanti/lua/autorun/client`.
3. Start a game and type `kanti_guide` in the console.

## Your own lines

1. Open `voice-line-baker.html` in your browser. It works offline.
2. Paste your dialogue, one `Name: line` per row. Press **Bake voice lines**, then **Download ZIP** and unpack it.
3. Run `python3 build.py FOLDER` with the unpacked folder. It needs Python and FFmpeg, and fills `addon` with your lines.

```lua
local mouth = 0
KantiPlayLine(1, function(level)
    mouth = level   -- 0 to 1 while the line plays
end)
```

One voice, English only.

## More

[The same tool on GitHub](https://github.com/kantiai/kanti-tts-baker) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=gmod&utm_medium=listing)

Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your addon.
