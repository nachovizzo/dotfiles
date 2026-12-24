if vim.fn.has("nvim-0.12") == 0 then
  local update = vim.fn.has("mac") == 1 and "brew upgrade neovim" or "pixi global update nvim"
  vim.api.nvim_echo({ { "This config needs Neovim 0.12 or newer. Run: " .. update, "WarningMsg" } }, true, {})
  return
end

vim.o.termguicolors = true -- before the colors
vim.o.number = true
vim.o.cursorline = true
vim.o.colorcolumn = "+1"
vim.o.linebreak = true
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.updatetime = 300 -- until the cursor counts as held

-- No bar at the bottom, as in VS Code: the row of the command line shows the problems, the position and the language, in
-- the color of the editor
vim.o.laststatus = 0
vim.o.rulerformat = "%50(%=%{%v:lua.vim.diagnostic.status()%}%#Comment#  Ln %l, Col %c  %{&filetype}%)"

-- The window's title is the file, also while the explorer or a search is open
vim.o.title = true
vim.o.titlestring = "nvim"
vim.api.nvim_create_autocmd({ "BufEnter", "BufFilePost" }, {
  callback = function()
    local name = vim.fn.expand("%:t")
    if vim.bo.buftype == "" and name ~= "" then vim.o.titlestring = name:gsub("%%", "%%%%") end
  end,
})

vim.o.swapfile = false
vim.o.writebackup = false
vim.o.undofile = true

require("filetypes")
require("options")
require("keys")
require("plugins")
require("bar")
require("ruler")
require("selection")
require("lsp")
