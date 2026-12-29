local host=arg[1]
local native=require("kanti_native")
package.loaded["plugin.kanti"]=native
kanti_native=native
local voice=dofile(host.."/voice.lua")
local f=assert(io.open("test/sentences.txt"))
local i=0
for text in f:lines() do
    i=i+1
    local result=nil
    voice.say(text,function(wav) result=wav end)
    while not result do voice.update(0.01) end
    assert(result:sub(1,4)=="RIFF")
    local bytes=result:sub(45)
    if i==1 then
        local blocks={}
        local done=false
        voice.stream(text,function(p) blocks[#blocks+1]=p end,nil,function() done=true end)
        while not done do voice.update(0.01) end
        assert(table.concat(blocks)==bytes)
    end
    io.write(string.format("%08d",#bytes))
    io.write(bytes)
end
assert(i==50 and not pcall(voice.say,"  ",print))
