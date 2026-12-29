local voice=require("kanti")
local audio
function voice.play(wav)
    if audio then audio:stop() end
    local file=love.filesystem.newFileData(wav,"npc.wav")
    audio=love.audio.newSource(file,"static")
    audio:play()
end
return voice
