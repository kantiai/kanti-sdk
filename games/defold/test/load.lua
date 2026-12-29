kanti_native=require("kanti_native")
local voice=require("kanti.voice")
local played,level=false,0
go={get=function()return "guide.wavc" end}
resource={set_sound=function(path,data) assert(path=="guide.wavc" and data:sub(1,4)=="RIFF") end}
sound={stop=function()end,play=function(path)assert(path=="#voice");played=true end}
voice.speak("Welcome home.",function(value)level=math.max(level,value) end)
local deadline=os.clock()+15
while not played or level<=0 do
    assert(os.clock()<deadline,"No speech")
    voice.update(0.008)
end
print("Defold ZIP module, WAV and meter passed")
