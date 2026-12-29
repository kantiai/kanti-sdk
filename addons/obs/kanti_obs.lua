-- Kanti Tiny Chat and Alert Reader for OBS Studio (Lua)
-- Watches a local alerts/chat text file, synthesizes each new line offline to 24 kHz WAV,
-- and triggers a configured OBS Media Source (ffmpeg_source) so speech routes cleanly into your stream mix.

local obs = obslua
local M = {}

M.sample_rate = 24000
M.default_seed = 0x5EED1234

local is_win = package.config:sub(1, 1) == "\\"
local default_cli = is_win and "kanti-tts.exe" or "kanti-tts"
local default_wav = (is_win and (os.getenv("TEMP") or "C:\\Windows\\Temp") or (os.getenv("TMPDIR") or "/tmp"))
  .. (is_win and "\\" or "/") .. "kanti_obs_alert.wav"

local cfg = {
  cli_path = default_cli,
  source_name = "Kanti TTS Alert",
  watch_file = "",
  output_wav = default_wav,
  seed = M.default_seed,
  last_size = 0,
  queue = {},
}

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

function M.format_alert(raw_line)
  local cleaned = trim(raw_line):gsub("[%c]", " "):gsub("%s+", " ")
  if cleaned == "" then return nil end
  if #cleaned > 280 then cleaned = cleaned:sub(1, 280) end
  return cleaned
end

function M.synthesize(cli_path, text, out_wav, seed)
  local cleaned = M.format_alert(text)
  if not cleaned then
    error("KantiEmptyTextError: alert text must not be empty")
  end
  local tmp_txt = out_wav .. ".txt"
  local tf = assert(io.open(tmp_txt, "w"))
  tf:write(cleaned)
  tf:close()
  local core = string.format(
    "%s --stdin -o %s --seed 0x%X < %s",
    shell_quote(cli_path),
    shell_quote(out_wav),
    seed or M.default_seed,
    shell_quote(tmp_txt)
  )
  local cmd = is_win and ('"' .. core .. '"') or core
  local ok = os.execute(cmd)
  os.remove(tmp_txt)
  if ok ~= true and ok ~= 0 then
    error("KantiSynthesisError: kanti-tts failed")
  end
  return out_wav
end

local function trigger_obs_media_source(wav_path)
  if not obs then return end
  local source = obs.obs_get_source_by_name(cfg.source_name)
  if source ~= nil then
    local settings = obs.obs_data_create()
    obs.obs_data_set_string(settings, "local_file", wav_path)
    obs.obs_data_set_bool(settings, "restart_on_activate", true)
    obs.obs_source_update(source, settings)
    obs.obs_source_media_restart(source)
    obs.obs_data_release(settings)
    obs.obs_source_release(source)
  end
end

local function poll_alerts()
  if cfg.watch_file == "" then return end
  local f = io.open(cfg.watch_file, "r")
  if not f then return end
  local size = f:seek("end")
  if size < cfg.last_size then cfg.last_size = 0 end
  if size > cfg.last_size then
    f:seek("set", cfg.last_size)
    local chunk = f:read("*a") or ""
    cfg.last_size = size
    for line in chunk:gmatch("[^\r\n]+") do
      local msg = M.format_alert(line)
      if msg then table.insert(cfg.queue, msg) end
    end
  end
  f:close()

  if #cfg.queue > 0 and cfg.output_wav ~= "" then
    local next_msg = table.remove(cfg.queue, 1)
    local ok = pcall(M.synthesize, cfg.cli_path, next_msg, cfg.output_wav, cfg.seed)
    if ok then
      trigger_obs_media_source(cfg.output_wav)
    end
  end
end

function script_description()
  return "Kanti Tiny offline chat and alert reader. English text to speech in 254 KB, engine included."
end

function script_properties()
  local props = obs.obs_properties_create()
  obs.obs_properties_add_path(props, "cli_path", "kanti-tts binary", obs.OBS_PATH_FILE, "", nil)
  obs.obs_properties_add_text(props, "source_name", "OBS Media Source name", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_path(props, "watch_file", "Alerts/chat text file to watch", obs.OBS_PATH_FILE, "*.txt", nil)
  obs.obs_properties_add_path(props, "output_wav", "Output WAV path", obs.OBS_PATH_FILE_SAVE, "*.wav", nil)
  return props
end

function script_defaults(settings)
  obs.obs_data_set_default_string(settings, "cli_path", default_cli)
  obs.obs_data_set_default_string(settings, "source_name", "Kanti TTS Alert")
  obs.obs_data_set_default_string(settings, "output_wav", default_wav)
end

function script_update(settings)
  cfg.cli_path = obs.obs_data_get_string(settings, "cli_path")
  cfg.source_name = obs.obs_data_get_string(settings, "source_name")
  cfg.watch_file = obs.obs_data_get_string(settings, "watch_file")
  cfg.output_wav = obs.obs_data_get_string(settings, "output_wav")
  obs.timer_remove(poll_alerts)
  if cfg.watch_file ~= "" then
    obs.timer_add(poll_alerts, 500)
  end
end

return M
