#!/usr/bin/env lua
local script_dir = debug.getinfo(1, "S").source:sub(2):match("(.*/)") or "./"
local repo_root = script_dir .. "../.."
local obs_kanti = dofile(repo_root .. "/obs/kanti_obs.lua")
local cli = repo_root .. "/core/native/build/kanti-tts"

assert(obs_kanti.format_alert("  New sub:   Alex!  ") == "New sub: Alex!")
assert(obs_kanti.format_alert("   ") == nil)
assert(not pcall(obs_kanti.synthesize, cli, "   ", (os.getenv("TMPDIR") or "/tmp") .. "/obs_empty.wav"))

local function read_lines(path)
  local out = {}
  local f = assert(io.open(path, "r"))
  for line in f:lines() do if line ~= "" then table.insert(out, line) end end
  f:close()
  return out
end

local sentences = read_lines(repo_root .. "/test/sentences.txt")
local expected = read_lines(repo_root .. "/test/expected.txt")
assert(#sentences == 50 and #expected == 50)

local function fnv1a_wav(wav)
  assert(wav:sub(1, 4) == "RIFF" and wav:sub(9, 12) == "WAVE")
  local pcm = wav:sub(45)
  local sum = 2166136261
  for i = 1, #pcm do
    sum = ((sum ~ pcm:byte(i)) * 16777619) & 0xFFFFFFFF
  end
  return math.floor(#pcm / 2), sum
end

local tmp_wav = (os.getenv("TMPDIR") or "/tmp") .. "/obs_line.wav"
for i = 1, #sentences do
  obs_kanti.synthesize(cli, sentences[i], tmp_wav)
  local f = assert(io.open(tmp_wav, "rb"))
  local wav = f:read("*a")
  f:close()
  local samples, sum = fnv1a_wav(wav)
  local got = string.format("%d %d %u", i, samples, sum)
  assert(got == expected[i], string.format("Sentence %d mismatch: %s != %s", i, got, expected[i]))
end
print("PASS obs: 50 of 50 sentences match, sample for sample")
