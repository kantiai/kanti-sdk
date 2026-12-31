local M = {}

M.sample_rate = 24000
M.default_seed = 0x5EED1234

M.config = {
  cli = "kanti-tts",
  seed = M.default_seed,
  min_build_seconds = 5,
  announce_builds = true,
  player = nil, -- for example { "mpv", "--no-video" }; found by itself when nil
}

local state = {
  job_id = nil,
  tmp_wav = nil,
  queue = {},
  speaking = false,
  build_started = nil,
}

local function trim(s)
  if type(s) ~= "string" then return "" end
  return s:match("^%s*(.-)%s*$")
end

local function now_ms()
  -- hrtime, not uv.now: uv.now stands still while :make blocks the editor.
  return (vim.uv or vim.loop).hrtime() / 1e6
end

local function warn(msg)
  vim.schedule(function() vim.notify("Kanti Tiny: " .. msg, vim.log.levels.ERROR) end)
end

local function detect_player()
  if M.config.player then return M.config.player end
  if vim.fn.has("mac") == 1 then
    return { "afplay" }
  elseif vim.fn.has("win32") == 1 then
    return { "powershell", "-NoProfile", "-Command" }
  end
  for _, cmd in ipairs({ { "paplay" }, { "aplay", "-q" }, { "pw-play" }, { "ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet" } }) do
    if vim.fn.executable(cmd[1]) == 1 then
      return cmd
    end
  end
  return nil
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
end

function M.stop()
  state.queue = {}
  if state.job_id then
    pcall(vim.fn.jobstop, state.job_id)
    state.job_id = nil
  end
  if state.tmp_wav then
    pcall(os.remove, state.tmp_wav)
    state.tmp_wav = nil
  end
  state.speaking = false
end

local function resolve_cli()
  if vim.fn.executable(M.config.cli) == 1 then
    return M.config.cli
  end
  local src = debug.getinfo(1, "S").source
  if src and src:sub(1, 1) == "@" then
    local dir = vim.fn.fnamemodify(src:sub(2), ":p:h:h:h:h")
    local ext = (vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1) and ".exe" or ""
    local cand = dir .. "/core/native/build/kanti-tts" .. ext
    if vim.fn.executable(cand) == 1 then
      return cand
    end
  end
  return M.config.cli
end

-- Two commands are called kanti-tts. The one built from C reads text from
-- standard input. The one from npm takes the text and the file as arguments.
local speaks_stdin = {}

local function command_for(text, wav, seed)
  local cli = resolve_cli()
  if vim.fn.executable(cli) ~= 1 then
    return nil, cli .. " was not found. Install it with: npm install -g kanti-tts"
  end
  if speaks_stdin[cli] == nil then
    vim.fn.system({ cli, "--version" })
    speaks_stdin[cli] = vim.v.shell_error == 0
  end
  if speaks_stdin[cli] then
    return { cli, "--stdin", "-o", wav, "--seed", string.format("0x%X", seed) }, nil, text
  end
  return { cli, text, wav }
end

local function next_in_queue()
  if state.speaking or #state.queue == 0 then return end
  local item = table.remove(state.queue, 1)
  local wav = vim.fn.tempname() .. ".wav"
  local cmd, problem, stdin = command_for(item.text, wav, item.seed or M.config.seed)
  if not cmd then
    state.queue = {}
    warn(problem)
    return
  end
  state.speaking = true
  state.tmp_wav = wav

  local job
  local stderr = {}
  local function finish()
    pcall(os.remove, wav)
    -- After a stop, a newer line may already be speaking: leave its state alone.
    if state.job_id ~= job then return end
    state.job_id = nil
    if state.tmp_wav == wav then state.tmp_wav = nil end
    state.speaking = false
    vim.schedule(next_in_queue)
  end

  job = vim.fn.jobstart(cmd, {
    stderr_buffered = true,
    on_stderr = function(_, data) stderr = data or {} end,
    on_exit = function(_, code)
      if state.job_id ~= job then
        pcall(os.remove, wav)
        return
      end
      if code ~= 0 then
        warn("could not make speech. " .. trim(table.concat(stderr, " ")))
        return finish()
      end
      local player = detect_player()
      if not player then
        warn("no sound player found. Install paplay, aplay, pw-play or ffplay, or set player in setup().")
        return finish()
      end
      local play_cmd = vim.deepcopy(player)
      if play_cmd[1] == "powershell" then
        local esc = wav:gsub("'", "''")
        table.insert(play_cmd, string.format("(New-Object System.Media.SoundPlayer '%s').PlaySync()", esc))
      else
        table.insert(play_cmd, wav)
      end
      job = vim.fn.jobstart(play_cmd, { on_exit = finish })
      state.job_id = job
      if job <= 0 then
        warn("could not start " .. play_cmd[1])
        finish()
      end
    end,
  })
  state.job_id = job
  if job <= 0 then
    warn("could not start " .. cmd[1])
    finish()
    return
  end
  if stdin then
    vim.fn.chansend(job, stdin)
  end
  vim.fn.chanclose(job, "stdin")
end

function M.speak(text, opts)
  local cleaned = trim(text)
  if cleaned == "" then
    error("KantiEmptyTextError: text to speak must not be empty")
  end
  table.insert(state.queue, { text = cleaned, seed = opts and opts.seed or M.config.seed })
  next_in_queue()
end

function M.say(text, out_wav, opts)
  local cleaned = trim(text)
  if cleaned == "" then
    error("KantiEmptyTextError: text to speak must not be empty")
  end
  local seed = (opts and opts.seed) or M.config.seed
  local cmd, problem, stdin = command_for(cleaned, out_wav, seed)
  if not cmd then
    error("KantiSynthesisError: " .. problem)
  end
  local res = vim.fn.system(cmd, stdin)
  if vim.v.shell_error ~= 0 then
    error("KantiSynthesisError: " .. tostring(res))
  end
  return out_wav
end

function M.read_selection()
  local mode = vim.fn.mode()
  local text
  if mode == "v" or mode == "V" or mode == "\22" then
    local start_pos = vim.fn.getpos("'<")
    local end_pos = vim.fn.getpos("'>")
    local lines = vim.api.nvim_buf_get_lines(0, start_pos[2] - 1, end_pos[2], false)
    text = table.concat(lines, " ")
  else
    text = vim.api.nvim_get_current_line()
  end
  M.speak(text)
end

function M.read_error_line()
  local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
  local diags = vim.diagnostic.get(0, { lnum = lnum })
  if #diags == 0 then
    diags = vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
  end
  if #diags == 0 then
    M.speak("No diagnostics in this buffer.")
    return
  end
  local d = diags[1]
  local line = (d.lnum or lnum) + 1
  local sev_names = { [1] = "error", [2] = "warning", [3] = "info", [4] = "hint" }
  local sev = sev_names[d.severity] or "diagnostic"
  M.speak(string.format("Line %d, %s: %s", line, sev, tostring(d.message or "")))
end

function M.on_quickfix_start()
  state.build_started = now_ms()
end

function M.on_quickfix_end()
  if not M.config.announce_builds or not state.build_started then return end
  local now = now_ms()
  local elapsed = (now - state.build_started) / 1000.0
  state.build_started = nil
  if elapsed < M.config.min_build_seconds then return end
  local qflist = vim.fn.getqflist()
  local errs = 0
  local first_err = nil
  for _, item in ipairs(qflist) do
    if item.valid == 1 and (item.type == "E" or item.type == "e" or item.type == "") then
      errs = errs + 1
      if not first_err then first_err = item end
    end
  end
  local secs = math.max(1, math.floor(elapsed + 0.5))
  if errs == 0 then
    M.speak(string.format("Build finished cleanly in %d seconds.", secs))
  else
    local msg = string.format("Build finished with %d errors in %d seconds.", errs, secs)
    if first_err and first_err.text and first_err.text ~= "" then
      msg = msg .. string.format(" Line %d: %s", first_err.lnum or 0, first_err.text)
    end
    M.speak(msg)
  end
end

return M
