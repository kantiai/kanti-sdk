-- Kanti Tiny for LÖVE 11: your characters talk, offline.
-- https://kantiai.com/?utm_source=love
local kanti = {sampleRate = 24000, defaultSeed = 0x5EED1234}
local folder = (...):gsub("%.init$", ""):gsub("%.", "/") .. "/"

local libraries = {OSX = "libkanti.dylib", Windows = "kanti.dll", Linux = "libkanti.so"}

-- Runs in its own thread, so a long line never holds up a frame.
local work = [[
local ffi = require("ffi")
local path, name = ...
require("love.sound")
ffi.cdef("int voice_render(const char *text, uint32_t seed, void (*sink)(const int16_t *, int, void *), void *user);")
local lib = ffi.load(path)
local jobs, answers = love.thread.getChannel(name .. "jobs"), love.thread.getChannel(name .. "answers")
local parts, count
local sink = ffi.cast("void (*)(const int16_t *, int, void *)", function(samples, n)
    parts[#parts + 1] = ffi.string(samples, n * 2)
    count = count + n
end)
local function render(text, seed) return lib.voice_render(text, seed, sink, nil) end
if jit then jit.off(render) end
while true do
    local job = jobs:demand()
    if job == "quit" then break end
    parts, count = {}, 0
    if render(job.text, job.seed) == 0 and count > 0 then
        local sound = love.sound.newSoundData(count, 24000, 16, 1)
        ffi.copy(sound:getFFIPointer(), table.concat(parts), count * 2)
        answers:push({id = job.id, sound = sound})
    else
        answers:push({id = job.id, error = "No speech in this text."})
    end
end
sink:free()
]]

local thread, jobs, answers
local waiting, last = {}, 0

local function start()
    if thread then return end
    local os = love.system and love.system.getOS() or jit.os
    local file = libraries[({["OS X"] = "OSX"})[os] or os]
    assert(file and (jit.arch == "x64" or file == "libkanti.dylib"), "Kanti Tiny has no library for " .. os .. " on " .. jit.arch)
    -- The system can only load a library from a real folder, not from inside a .love file.
    local source = folder .. "bin/" .. file
    local data = assert(love.filesystem.read("data", source))
    local copy = "kanti-1.0.1-" .. file
    local info = love.filesystem.getInfo(copy)
    if not info or info.size ~= data:getSize() then assert(love.filesystem.write(copy, data)) end
    local name = "kanti" .. tostring({}):gsub("%W", "")
    jobs, answers = love.thread.getChannel(name .. "jobs"), love.thread.getChannel(name .. "answers")
    thread = love.thread.newThread(work)
    thread:start(love.filesystem.getSaveDirectory() .. "/" .. copy, name)
end

local function check(text, seed)
    if type(text) ~= "string" or not text:find("%S") or text:find("%z") then
        error("Enter some English text.", 3)
    end
    return seed or kanti.defaultSeed
end

-- Make a line. done(soundData) runs from kanti.update when it is ready, done(nil, message) if it fails.
function kanti.say(text, done, seed)
    seed = check(text, seed)
    start()
    last = last + 1
    waiting[last] = done
    jobs:push({id = last, text = text, seed = seed})
    return last
end

local Voice = {}
Voice.__index = Voice
local voices = setmetatable({}, {__mode = "k"})

-- One talking character. voice.loudness runs from 0 to 1 while a line plays.
function kanti.newVoice()
    local voice = setmetatable({loudness = 0, volume = 1, pitch = 1}, Voice)
    voices[voice] = true
    return voice
end

function Voice:speak(text, seed)
    self:stop()
    self.line = kanti.say(text, function(sound, message)
        if not sound then error(message, 0) end
        self.line, self.sound = nil, sound
        self.source = love.audio.newSource(sound)
        self.source:setVolume(self.volume)
        self.source:setPitch(self.pitch)
        self.source:play()
    end, check(text, seed))
end

function Voice:isSpeaking() return self.line ~= nil or self.source ~= nil end

function Voice:stop()
    if self.line then waiting[self.line] = nil end
    if self.source then self.source:stop() end
    self.line, self.source, self.sound, self.loudness = nil, nil, nil, 0
end

local function level(sound, from)
    local count = sound:getSampleCount()
    local to = math.min(from + 480, count)
    if from >= to then return 0 end
    local sum = 0
    for i = from, to - 1 do
        local x = sound:getSample(i)
        sum = sum + x * x
    end
    return math.min(1, 6 * math.sqrt(sum / (to - from)))
end

-- Call this from love.update.
function kanti.update()
    if thread and thread:getError() then error(thread:getError()) end
    local answer = answers and answers:pop()
    while answer do
        local done = waiting[answer.id]
        waiting[answer.id] = nil
        if done then done(answer.sound, answer.error) end
        answer = answers:pop()
    end
    for voice in pairs(voices) do
        if voice.source then
            if voice.source:isPlaying() then
                voice.loudness = level(voice.sound, voice.source:tell("samples"))
            elseif voice.source:tell("samples") == 0 then
                voice:stop()
            end
        end
    end
end

return kanti
