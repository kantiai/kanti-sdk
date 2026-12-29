#!/usr/bin/env lua
local script_dir = debug.getinfo(1, "S").source:sub(2):match("(.*/)") or "./"
local kanti = dofile(script_dir .. "../KantiTinyVoice.lua")
local cli = script_dir .. "../../core/native/build/kanti-tts"
local out = script_dir .. "reaper-demo.wav"
kanti.synthesize(cli, "Track one, cue point ready.", out)
print("Wrote " .. out)
