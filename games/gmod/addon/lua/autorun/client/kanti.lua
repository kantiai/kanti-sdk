local lines={
{"sound/kanti/kt_0001_mira.wav"},
{"sound/kanti/kt_0002_theo.wav"},
{"sound/kanti/kt_0003_mira.wav"}
}
local active, serial=nil,0
function KantiPlayLine(n,loudness)
    local clips=assert(lines[n],"Unknown voice line")
    serial=serial+1
    local number=serial
    if IsValid(active) then active:Stop() end
    hook.Remove("Think","KantiMouth")
    local function advance(i)
        if not clips[i] then
            if loudness then loudness(0) end
            return
        end
        sound.PlayFile(clips[i],"",function(channel,code,reason)
            if not IsValid(channel) then ErrorNoHalt(tostring(reason)) return end
            if serial~=number then channel:Stop() return end
            active=channel
            hook.Add("Think","KantiMouth",function()
                if not IsValid(channel) or channel:GetState()==GMOD_CHANNEL_STOPPED then
                    hook.Remove("Think","KantiMouth")
                    advance(i+1)
                elseif loudness then
                    local l,r=channel:GetLevel()
                    loudness(math.min(1,math.max(l,r)*4))
                end
            end)
        end)
    end
    advance(1)
end
