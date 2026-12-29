-- @description Kanti Tiny Voiceover Generator for REAPER
-- @version 1.0.0
-- @author Kanti AI
-- @about English text to speech in 254 KB, engine included. Synthesizes offline 24 kHz WAV dialogue and inserts it at the edit cursor.

local M = {}
M.sample_rate = 24000
M.default_seed = 0x5EED1234

local is_win = package.config:sub(1, 1) == "\\"

local function trim(s)
  if type(s) ~= "string" then return "" end
  return s:match("^%s*(.-)%s*$")
end

local function shell_quote(s)
  if is_win then
    return '"' .. tostring(s):gsub('"', '""') .. '"'
  end
  return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function file_exists(p)
  local f = io.open(p, "rb")
  if f then f:close(); return true end
  return false
end

function M.synthesize(cli_path, text, out_wav, seed)
  local cleaned = trim(text)
  if cleaned == "" then
    error("KantiEmptyTextError: text to speak must not be empty")
  end
  local s = seed or M.default_seed
  local tmp_txt = out_wav .. ".txt"
  local f = assert(io.open(tmp_txt, "w"))
  f:write(cleaned)
  f:close()
  local core = string.format(
    "%s --stdin -o %s --seed 0x%X < %s",
    shell_quote(cli_path),
    shell_quote(out_wav),
    s,
    shell_quote(tmp_txt)
  )
  local cmd = is_win and ('"' .. core .. '"') or core
  local ok = os.execute(cmd)
  os.remove(tmp_txt)
  if ok ~= true and ok ~= 0 then
    error("KantiSynthesisError: failed to run " .. tostring(cli_path))
  end
  return out_wav
end

-- Execute inside REAPER when reaper global is present
if type(reaper) == "table" and reaper.GetUserInputs then
  local ok, user_text = reaper.GetUserInputs("Kanti Tiny Voice", 1, "Dialogue line:,extrawidth=260", "Welcome to REAPER.")
  if ok and trim(user_text) ~= "" then
    local script_dir = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"
    local exe = is_win and "kanti-tts.exe" or "kanti-tts"
    local cli = os.getenv("KANTI_BIN")
    if not cli or cli == "" then
      for _, cand in ipairs({
        script_dir .. exe,
        script_dir .. "../core/native/build/" .. exe,
      }) do
        if file_exists(cand) then
          cli = cand
          break
        end
      end
      cli = cli or exe
    end
    local proj_path = reaper.GetProjectPath("")
    local sep = is_win and "\\" or "/"
    local out_wav = proj_path .. sep .. "kanti_vo_" .. tostring(os.time()) .. ".wav"
    local status, err = pcall(M.synthesize, cli, user_text, out_wav, M.default_seed)
    if status then
      reaper.Undo_BeginBlock()
      reaper.InsertMedia(out_wav, 0)
      reaper.Undo_EndBlock("Insert Kanti Tiny voiceover", -1)
    else
      reaper.ShowMessageBox(tostring(err), "Kanti Tiny Voice", 0)
    end
  end
end

return M
