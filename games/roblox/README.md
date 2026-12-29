# Kanti Tiny for Roblox

Open baker/kanti-lines.html, paste dialogue and download the ZIP. Import the WAVs with Studio's Asset Manager. After moderation, grant the experience access. Paste the numeric asset IDs beside the file names in KantiLines.luau. Use that file as a ModuleScript named KantiLines in ReplicatedStorage. Put this LocalScript in StarterPlayerScripts with a Guide model in Workspace.

```lua
local play = require(game.ReplicatedStorage.KantiLines)
local npc = workspace.Guide
play(1, npc.Head, function(level)
    npc.Mouth.Size = Vector3.new(1, 0.1 + level, 0.1)
end)
```

Play returns a stop function. It chains the parts of a long line. Build from the `games` folder with `baker/kanti-lines baker/example/script.csv out/`. See [Roblox audio assets](https://create.roblox.com/docs/audio/assets).
