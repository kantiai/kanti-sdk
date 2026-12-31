-- The real LÖVE without a window: 50 lines, one line to its end, stop, blank text.
local bit = require("bit")
local kanti = require("kanti")
local sentences, expected, asked, checked = {}, {}, 0, 0
local voice, peak, step, started = nil, 0, "lines", love.timer.getTime()

function love.errorhandler(message)
    io.stderr:write(debug.traceback(message), "\n")
    return function() return 1 end
end

local function checksum(sound)
    local hash = 2166136261
    local bytes = sound:getString()
    for i = 1, #bytes do
        local x = bit.bxor(hash, bytes:byte(i))
        hash = bit.tobit(bit.lshift(x, 24) + x * 403)
    end
    return hash < 0 and hash + 4294967296 or hash
end

function love.load()
    love.audio.setVolume(0)
    for line in love.filesystem.lines("sentences.txt") do sentences[#sentences + 1] = line end
    for line in love.filesystem.lines("expected.txt") do expected[#expected + 1] = line end
    for i, text in ipairs(sentences) do
        kanti.say(text, function(sound, message)
            assert(sound, message)
            local row = string.format("%d %d %.0f", i, sound:getSampleCount(), checksum(sound))
            assert(row == expected[i], row)
            checked = checked + 1
        end)
    end
    for _, bad in ipairs({"", "  ", 5, "a\0b"}) do assert(not pcall(kanti.say, bad)) end
end

function love.update()
    kanti.update()
    if step == "lines" and checked == 50 then
        voice, step = kanti.newVoice(), "play"
        voice:speak("Welcome home.")
    elseif step == "play" then
        peak = math.max(peak, voice.loudness)
        if not voice:isSpeaking() then
            assert(peak > 0.3 and voice.loudness == 0, peak)
            voice:speak("This line is cut short.")
            step = "stop"
        end
    elseif step == "stop" and voice.loudness > 0 then
        voice:stop()
        assert(not voice:isSpeaking() and voice.loudness == 0 and love.audio.getActiveSourceCount() == 0)
        voice:speak("Nobody hears this one.")
        voice:stop()
        step = "end"
        print(string.format("LÖVE %d.%d on %s: 50/50, a line to its end, mouth peak %.2f, stop, blank text",
            select(1, love.getVersion()), select(2, love.getVersion()), jit.os .. " " .. jit.arch, peak))
        love.event.quit(0)
    end
    assert(love.timer.getTime() - started < 60, "timeout in step " .. step .. ", " .. checked .. " lines")
    love.timer.sleep(0.002)
end
