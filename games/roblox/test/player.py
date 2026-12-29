from pathlib import Path
import re,subprocess,sys
path=Path(sys.argv[1])
lines=(path/'KantiLines.luau').read_text()
ids=iter(range(1,51))
code=re.sub(r'"" --\[\[kt_',lambda m:f'"{next(ids)}" --[[kt_',lines)
assert next(ids,None) is None
# Inline the generated ModuleScript for the standalone Luau VM.
stub='''
local played, destroyed, current, tick
local function connect(_,f)
    tick=f
    return {Disconnect=function() tick=nil end}
end
local game={GetService=function(_,name)
    if name=="RunService" then return {Heartbeat={Connect=connect}} end
    return {}
end}
local Instance={new=function(kind)
    assert(kind=="Sound")
    local sound={PlaybackLoudness=200}
    sound.Ended={Connect=function(_,f)
        current=f
        return {Disconnect=function() current=nil end}
    end}
    function sound:Play() played=self.SoundId end
    function sound:Destroy() destroyed=true end
    return sound
end}
local play=(function()
'''
proof='''
end)()
for i=1,50 do
    local level
    destroyed=false
    play(i,nil,function(v) level=v end)
    assert(played=="rbxassetid://"..i and not destroyed)
    tick()
    assert(math.abs(level-.4)<.0001)
    current()
    assert(destroyed and not tick and not current and level==0)
end
assert(not pcall(play,0))
assert(not pcall(play,51))
print("Luau VM 50/50 IDs plus mouth, completion, invalid index")
'''
(path/'test.luau').write_text(stub+code+proof)
subprocess.run(['luau',str(path/'test.luau')],check=True)
