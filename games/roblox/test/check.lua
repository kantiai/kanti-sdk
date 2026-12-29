local played={}
local sound={}
local advance
function sound:Play() table.insert(played,self.SoundId) end
function sound:Destroy() end
sound.Ended={Connect=function(_,f) advance=f return {Disconnect=function() end} end}
Instance={new=function() return sound end}
game={GetService=function() return {} end}
local file=assert(io.open("baker/build/KantiLines.luau"))
local i=0
local src=file:read("*a"):gsub('""',function() i=i+1 return '"'..i..'"' end)
local play=assert(load(src))()
play(2)
assert(played[1]=="rbxassetid://2")
advance()
assert(not pcall(play,0))
print("Luau line 2 and unknown ID passed in Lua host")
