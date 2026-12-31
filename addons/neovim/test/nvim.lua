-- Runs inside the real Neovim, with no window:
--   KANTI_CLI=/path/to/kanti-tts nvim --headless --clean -l test/nvim.lua SENTENCES EXPECTED
local here = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:append(here)
vim.cmd("runtime! plugin/kanti.lua")
local kanti = require("kanti")
local played = vim.fn.tempname()
vim.fn.writefile({ "#!/bin/sh", "wc -c < \"$1\" >> " .. played }, played .. ".sh")
vim.fn.setfperm(played .. ".sh", "rwx------")
kanti.setup({ cli = vim.env.KANTI_CLI, player = { played .. ".sh" }, min_build_seconds = 0.5 })

local function plays(n, what)
  assert(vim.wait(20000, function()
    return vim.fn.filereadable(played) == 1 and #vim.fn.readfile(played) >= n
  end, 20), "not played: " .. what)
  local size = tonumber(vim.trim(vim.fn.readfile(played)[n]))
  assert(size > 10000, what .. " made no sound")
end

local bit = require("bit")
local function fnv(pcm)
  local sum = 2166136261
  for i = 1, #pcm do
    sum = bit.bxor(sum, pcm:byte(i))
    -- 16777619 = 2^24 + 403, kept below 2^53 so the doubles stay exact
    sum = (bit.band(sum, 255) * 16777216 + (sum % 4294967296) * 403) % 4294967296
  end
  return sum
end

if arg[1] then
  local want = vim.fn.readfile(arg[2])
  local wav, same = vim.fn.tempname() .. ".wav", 0
  for i, line in ipairs(vim.fn.readfile(arg[1])) do
    kanti.say(line, wav)
    local pcm = vim.fn.readblob(wav):sub(45)
    local got = string.format("%d %d %.0f", i, #pcm / 2, fnv(pcm))
    assert(got == want[i], got .. " is not " .. want[i])
    same = same + 1
  end
  assert(same == 50)
  print("50 of 50 sentences match, sample for sample")
end

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "First line here.", "Second line here." })
vim.cmd("KantiRead")
plays(1, "KantiRead")
vim.cmd("1,2KantiRead")
plays(2, "KantiRead with a range")
vim.cmd("KantiRead Hello from the command line.")
plays(3, "KantiRead with text")
vim.diagnostic.set(vim.api.nvim_create_namespace("t"), 0, { { lnum = 0, col = 0, severity = 1, message = "Missing bracket." } })
vim.cmd("KantiReadError")
plays(4, "KantiReadError")
vim.o.makeprg = "sleep 1"
vim.cmd("silent make!")
plays(5, "a finished :make")
-- Stop, then speak at once: the new line is heard.
kanti.speak("This one is stopped.")
vim.cmd("KantiStop")
kanti.speak("This one is heard.")
plays(6, "speech after a stop")
vim.wait(1500)
assert(#vim.fn.readfile(played) == 6, "a stopped line was played")
-- A missing command is reported, not hidden. (In kanti-sdk a command built from C steps in.)
if vim.fn.executable(here .. "/../core/native/build/kanti-tts") == 0 then
local said
vim.notify = function(m) said = m end
kanti.setup({ cli = "no-such-kanti" })
kanti.speak("Nobody hears this.")
vim.wait(500, function() return said ~= nil end)
assert(said and said:find("npm install -g kanti-tts", 1, true), "no message for a missing command")
end
print("PASS neovim: commands, :make, stop and errors work in " .. tostring(vim.version()))
os.remove(played); os.remove(played .. ".sh")
