-- Example lazy.nvim configuration for Kanti Tiny
local kanti = require("kanti")
kanti.setup({
  cli = "kanti-tts",
  min_build_seconds = 5,
  announce_builds = true,
})
vim.keymap.set({ "n", "v" }, "<leader>kr", ":KantiRead<CR>", { desc = "Kanti: Read selection" })
vim.keymap.set("n", "<leader>ke", ":KantiReadError<CR>", { desc = "Kanti: Read error line" })
vim.keymap.set("n", "<leader>kx", ":KantiStop<CR>", { desc = "Kanti: Stop speaking" })
