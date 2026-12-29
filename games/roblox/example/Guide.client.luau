local playLine = require(game.ReplicatedStorage.KantiLines)
local npc = workspace.Guide
playLine(1, npc.Head, function(level)
    npc.Mouth.Size = Vector3.new(1, 0.1 + level, 0.1)
end)
