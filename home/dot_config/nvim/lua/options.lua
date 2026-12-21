-- The options that Neovim and VS Code share
vim.g.mapleader = " "

vim.o.clipboard = "unnamed"
vim.o.textwidth = 100
vim.o.whichwrap = "b,s,<,>,h,l"

vim.o.hlsearch = false
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"

-- vim-sleuth changes these to what a file already uses
vim.o.expandtab = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.softtabstop = -1
vim.o.smartindent = true

-- Enter and o do not continue a comment. After the file types, which turn it on
vim.api.nvim_create_autocmd("FileType", { command = "setlocal formatoptions-=r formatoptions-=o" })
