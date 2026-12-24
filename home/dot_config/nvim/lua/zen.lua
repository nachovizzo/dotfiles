-- Zen mode: only the text, without its problems, until the same key ends it. Not the one of Snacks, a floating window that
-- closes when another one, like the explorer, opens
local on, tmux, problems = false, false, true

local function toggle_tmux()
  vim.system({ "tmux", "resize-pane", "-Z", ";", "set", "status", on and "off" or "on" }):wait()
end

local function show_numbers(win)
  if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" then vim.wo[win].number = not on end
end

local function toggle(with_tmux) -- with tmux, also without its other panes and its bar
  on = not on
  vim.o.showtabline, vim.o.laststatus, vim.o.ruler = on and 0 or 2, on and 0 or 2, not on
  vim.tbl_map(show_numbers, vim.api.nvim_list_wins())
  if on then problems = vim.diagnostic.is_enabled() end
  vim.diagnostic.enable(not on and problems)
  if on then tmux = with_tmux and vim.env.TMUX end
  if tmux then toggle_tmux() end
end

-- A window remembers the numbers of each file that it showed
vim.api.nvim_create_autocmd("BufWinEnter", { callback = function() show_numbers(0) end })
vim.api.nvim_create_autocmd("VimLeavePre", { callback = function()
  if on and tmux then
    on = false
    toggle_tmux()
  end
end })

vim.keymap.set("n", "Z", function() toggle(false) end)
vim.keymap.set("n", "<leader>z", function() toggle(true) end)
