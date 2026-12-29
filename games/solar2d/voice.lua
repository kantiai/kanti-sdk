kanti_native=require("plugin.kanti")
local voice=require("kanti")
local serial=0
local active,channel
function voice.path()
    serial=serial+1
    return system.pathForFile("kanti_"..serial..".wav",system.TemporaryDirectory)
end
function voice.play(_,path)
    if channel then audio.stop(channel) end
    if active then audio.dispose(active) end
    active=audio.loadSound(path:match("[^/\\]+$"),system.TemporaryDirectory)
    os.remove(path)
    channel=audio.play(active)
end
return voice
