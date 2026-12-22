if vim.fn.has("nvim-0.12") == 0 then
  local update = vim.fn.has("mac") == 1 and "brew upgrade neovim" or "pixi global update nvim"
  vim.api.nvim_echo({ { "This config needs Neovim 0.12 or newer. Run: " .. update, "WarningMsg" } }, true, {})
  return
end

vim.o.termguicolors = true -- before the colors
vim.o.number = true
vim.o.signcolumn = "number"
vim.o.cursorline = true
vim.o.colorcolumn = "+1"
vim.o.linebreak = true
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.updatetime = 300 -- until the cursor counts as held

vim.o.swapfile = false
vim.o.writebackup = false
vim.o.undofile = true

-- In a chezmoi source, dot_zshrc is .zshrc
vim.filetype.add({
  filename = { [".aliases"] = "sh" },
  pattern = { [".*/dot_([^/]*)"] = function(_, _, name) return vim.filetype.match({ filename = "." .. name }) end },
})

require("options")
require("keys")
require("plugins")
require("lsp")
