-- A bar after the number of the lines that changed since the last git add or commit, as in VS Code. mini.diff finds the
-- changes, and its signs are drawn here because Neovim would put them before the numbers, or instead of them
require("mini.diff").setup({
  view = { style = "sign" },
  mappings = { apply = "", reset = "", textobject = "", goto_first = "", goto_prev = "", goto_next = "", goto_last = "" },
})
vim.o.signcolumn = "no"

local signs = vim.api.nvim_get_namespaces().MiniDiffViz
function _G.change_bar()
  if not vim.wo.number then return "" end
  local line = { vim.v.lnum - 1, 0 }
  local sign = vim.api.nvim_buf_get_extmarks(0, signs, line, line, { details = true, limit = 1 })[1]
  local color = sign and sign[4].sign_hl_group
  if not color then return " " end
  return "%$" .. color .. "$" .. (color == "MiniDiffSignDelete" and "▁" or "┃")
end
vim.o.statuscolumn = "%=%l%{%v:lua.change_bar()%}"
