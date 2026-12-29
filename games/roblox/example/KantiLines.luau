-- Kanti Tiny. Paste each approved audio ID between the matching quotes.
local lines = {
    { "" --[[kt_0001_Mira.wav]] },
    { "" --[[kt_0002_Theo.wav]] },
    { "" --[[kt_0003_Mira.wav]] },
}
local run = game:GetService("RunService")
local function playLine(n, parent, loudness)
    local ids = assert(lines[n], "Unknown line")
    for _, id in ipairs(ids) do
        assert(id:match("^%d+$"), "Enter the audio ID for line " .. n)
    end
    local sound = Instance.new("Sound")
    sound.Parent = parent or game:GetService("SoundService")
    local index = 0
    local meter, ended
    local function stop()
        if meter then meter:Disconnect() end
        if ended then ended:Disconnect() end
        sound:Destroy()
        if loudness then loudness(0) end
    end
    local function advance()
        index = index + 1
        if not ids[index] then stop() return end
        sound.SoundId = "rbxassetid://" .. ids[index]
        sound:Play()
    end
    if loudness then
        meter = run.Heartbeat:Connect(function()
            loudness(math.clamp(sound.PlaybackLoudness / 500, 0, 1))
        end)
    end
    ended = sound.Ended:Connect(advance)
    advance()
    return stop
end
return playLine
