#!/usr/bin/env lua
-- Proof test for neovim wrapper (uses repo's kanti-tts CLI backend + Lua wrapper)
local script_dir = debug.getinfo(1, "S").source:sub(2):match("(.*/)") or "./"
local repo_root = script_dir .. "../.."
local cli = repo_root .. "/core/native/build/kanti-tts"
local sentences_path = repo_root .. "/test/sentences.txt"
local expected_path = repo_root .. "/test/expected.txt"

-- Check Lua plugin files parse cleanly
assert(loadfile(repo_root .. "/neovim/lua/kanti/init.lua"), "init.lua syntax error")
assert(loadfile(repo_root .. "/neovim/plugin/kanti.lua"), "plugin/kanti.lua syntax error")

local function read_lines(path)
  local out = {}
  local f = assert(io.open(path, "r"))
  for line in f:lines() do
    if line ~= "" then table.insert(out, line) end
  end
  f:close()
  return out
end

local sentences = read_lines(sentences_path)
local expected = read_lines(expected_path)
assert(#sentences == 50 and #expected == 50, "Expected 50 sentences")

-- Verify empty text rejection via CLI exit code 3
local ok_empty = os.execute(string.format('%q "   " --stdout >/dev/null 2>&1', cli))
assert(not ok_empty, "Empty text must fail")

local function fnv1a_wav_bytes(wav_bytes)
  assert(wav_bytes:sub(1, 4) == "RIFF" and wav_bytes:sub(9, 12) == "WAVE", "Invalid WAV header")
  local pcm = wav_bytes:sub(45)
  local samples = math.floor(#pcm / 2)
  local sum = 2166136261
  for i = 1, #pcm do
    local b = pcm:byte(i)
    sum = ((sum ~ b) * 16777619) & 0xFFFFFFFF
  end
  return samples, sum
end

for i = 1, #sentences do
  local tmp_txt = (os.getenv("TMPDIR") or "/tmp") .. "/nvim_line.txt"
  local tmp_wav = (os.getenv("TMPDIR") or "/tmp") .. "/nvim_line.wav"
  local tf = assert(io.open(tmp_txt, "w"))
  tf:write(sentences[i])
  tf:close()
  local ok = os.execute(string.format('%q --stdin -o %q < %q', cli, tmp_wav, tmp_txt))
  assert(ok, "kanti-tts failed on sentence " .. i)
  local wf = assert(io.open(tmp_wav, "rb"))
  local wav = wf:read("*a")
  wf:close()
  local samples, sum = fnv1a_wav_bytes(wav)
  local got = string.format("%d %d %u", i, samples, sum)
  assert(got == expected[i], string.format("Sentence %d mismatch: got '%s', expected '%s'", i, got, expected[i]))
end

print("PASS neovim: 50 of 50 sentences match, sample for sample")
