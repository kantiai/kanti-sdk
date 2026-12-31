# Talking NPCs for Roblox

Paste a script, get one voice file per line and a Luau player that plays the lines and moves the mouth. No recording, no API key, no HttpService.

![An NPC with the line: The ferry leaves at six. Next to him the Luau code that makes him say it](preview.png)

**[Hear the voice](https://kantiai.com/?utm_source=roblox&utm_medium=listing)**: type a sentence and listen in your browser.

## Start

1. [Download this repository](https://github.com/kantiai/kanti-tts-roblox/archive/refs/heads/main.zip) and open `voice-line-baker.html` in your browser. It works offline.
2. Paste your dialogue, one `Name: line` per row. Press **Bake voice lines**, listen, then **Download ZIP**.
3. In Roblox Studio, open the Asset Manager and import the WAV files. Wait until they are approved and allow your experience to use them.
4. Put `KantiLines.luau` from the ZIP into **ReplicatedStorage** as a ModuleScript called `KantiLines`. Paste each audio ID beside its file name.
5. Add a LocalScript to **StarterPlayerScripts**, with a model called Guide in Workspace that has a Head and a Mouth:

```lua
local play = require(game.ReplicatedStorage.KantiLines)
local npc = workspace.Guide

play(1, npc.Head, function(level)
    npc.Mouth.Size = Vector3.new(1, 0.1 + level, 0.1)
end)
```

## The player

`play(line, parent, onLoudness)` plays a line by its number. The sound comes from `parent`, so it gets quieter as the player walks away. `onLoudness` gets a number from 0 to 1 in every frame. It returns a function that stops the line. Long lines in several files play one after the other.

Roblox limits how many sounds you can upload a month. See [Audio assets](https://create.roblox.com/docs/audio/assets). One voice, English only.

## More

[The same tool on GitHub](https://github.com/kantiai/kanti-tts-baker) · [Other engines](https://github.com/kantiai/kanti-sdk/tree/main/games) · [A voice of your own](https://kantiai.com/for-products/?utm_source=roblox&utm_medium=listing)

Free for commercial games. Apache-2.0 for the code and the voice. Keep LICENSE, NOTICE and CMUDICT-LICENSE with your game.
