-- The column at textwidth goes on below the last line, as in VS Code. Neovim only draws it next to text, so a floating
-- window, one character wide, covers the rest
local rulers = {} -- the one of each window

local function update(win)
  local ruler = rulers[win]
  if ruler and not vim.api.nvim_win_is_valid(ruler) then ruler = nil end
  local config
  if vim.api.nvim_win_is_valid(win) and vim.wo[win].colorcolumn == "+1" then
    local info, view = vim.fn.getwininfo(win)[1], vim.api.nvim_win_call(win, vim.fn.winsaveview)
    local text = vim.api.nvim_win_text_height(win, { start_row = view.topline - 1, start_vcol = view.skipcol })
    local row = text.all + view.topfill
    local col = info.textoff + vim.bo[info.bufnr].textwidth - view.leftcol
    if vim.bo[info.bufnr].textwidth > 0 and row < info.height and col >= info.textoff and col < info.width then
      config = {
        relative = "win",
        win = win,
        row = row,
        col = col,
        width = 1,
        height = info.height - row,
        style = "minimal",
        border = "none",
        focusable = false,
        zindex = (vim.api.nvim_win_get_config(win).zindex or 0) + 1,
      }
    end
  end
  if not config then
    if ruler then vim.api.nvim_win_close(ruler, true) end
    ruler = nil
  elseif not ruler then
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    ruler = vim.api.nvim_open_win(buf, false, vim.tbl_extend("error", config, { noautocmd = true }))
    vim.wo[ruler].winhighlight = "NormalFloat:ColorColumn,EndOfBuffer:ColorColumn"
    vim.wo[ruler].colorcolumn = ""
  else
    vim.api.nvim_win_set_config(ruler, config)
  end
  rulers[win] = ruler
end

-- Whenever a window is drawn. Windows can not change during that, so right after
local pending = {}
local function schedule(win)
  if pending[win] then return end
  pending[win] = true
  vim.schedule(function()
    pending[win] = nil
    if vim.fn.getcmdwintype() == "" then update(win) end
  end)
end
vim.api.nvim_set_decoration_provider(vim.api.nvim_create_namespace("ruler"), {
  on_win = function(_, win)
    if rulers[win] or vim.wo[win].colorcolumn == "+1" then schedule(win) end
    return false
  end,
})
vim.api.nvim_create_autocmd("WinClosed", { callback = function(event) schedule(tonumber(event.match)) end })
