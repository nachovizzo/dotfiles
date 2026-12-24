-- The visual selection goes up to the right edge of the window, over the column at textwidth, as in VS Code. With v, the
-- last line still ends at the cursor
local namespace = vim.api.nvim_create_namespace("selection")
local first, last

vim.api.nvim_set_decoration_provider(namespace, {
  on_win = function(_, _, buf)
    local mode = vim.api.nvim_get_mode().mode
    if (mode ~= "v" and mode ~= "V") or buf ~= vim.api.nvim_get_current_buf() then return false end
    first, last = vim.fn.line("v"), vim.fn.line(".")
    if first > last then first, last = last, first end
    if mode == "v" then last = last - 1 end
  end,
  on_line = function(_, _, buf, row)
    if row + 1 < first or row + 1 > last then return end
    local text = vim.api.nvim_buf_get_lines(buf, row, row + 1, true)[1]
    vim.api.nvim_buf_set_extmark(buf, namespace, row, #text, {
      end_row = row + 1,
      end_col = 0,
      hl_group = "Visual",
      hl_eol = true,
      strict = false, -- the last line has no next one
      ephemeral = true,
    })
  end,
})
