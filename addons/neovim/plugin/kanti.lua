if vim.g.loaded_kanti_tts then
  return
end
vim.g.loaded_kanti_tts = 1

local kanti = require("kanti")

vim.api.nvim_create_user_command("KantiRead", function(opts)
  if opts.args ~= "" then
    kanti.speak(opts.args)
  elseif opts.range > 0 then
    local lines = vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false)
    kanti.speak(table.concat(lines, " "))
  else
    kanti.read_selection()
  end
end, { nargs = "?", range = true, desc = "Speak text, selection, or current line with Kanti Tiny" })

vim.api.nvim_create_user_command("KantiReadError", function()
  kanti.read_error_line()
end, { desc = "Speak LSP diagnostic at cursor or first buffer error" })

vim.api.nvim_create_user_command("KantiStop", function()
  kanti.stop()
end, { desc = "Stop Kanti Tiny speech playback" })

local group = vim.api.nvim_create_augroup("KantiTinyBuild", { clear = true })
vim.api.nvim_create_autocmd("QuickFixCmdPre", {
  group = group,
  callback = function() kanti.on_quickfix_start() end,
})
vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  group = group,
  callback = function() kanti.on_quickfix_end() end,
})
