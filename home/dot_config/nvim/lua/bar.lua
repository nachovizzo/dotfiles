-- The row at the bottom has the color of the editor, or the one of the bar with the tabs. Space - switches, and it is
-- remembered. In zen mode always the one of the editor
local M = {}

function M.update()
  local bar = vim.g.BOTTOM_BAR == 1 and vim.o.showtabline ~= 0
  local color = vim.api.nvim_get_hl(0, { name = "Title", link = false })
  color.bg = bar and vim.api.nvim_get_hl(0, { name = "TabLineFill", link = false }).bg or nil
  vim.api.nvim_set_hl(0, "MsgArea", color)
end

vim.api.nvim_create_autocmd({ "VimEnter", "ColorScheme" }, { callback = M.update })

vim.keymap.set("n", "<leader>-", function()
  vim.g.BOTTOM_BAR = vim.g.BOTTOM_BAR == 1 and 0 or 1
  vim.cmd.wshada()
  M.update()
end)

return M
