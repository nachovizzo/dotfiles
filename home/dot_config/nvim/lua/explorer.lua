-- The file explorer, which looks and works like Float Explorer in VS Code
-- The file from after its license, which says nothing about it. Scrolling up shows it.
local function preview_after_license(ctx)
  Snacks.picker.preview.file(ctx)
  local lines = vim.api.nvim_buf_get_lines(ctx.buf, 0, 200, false)
  local comment = vim.regex([[^\s*\(//\|/\*\|\*\|#\(\s\|!\|$\)\|--\|%\|;\|<!--\|$\)]])
  local license = 0
  while lines[license + 1] and comment:match_str(lines[license + 1]) do
    license = license + 1
  end
  local text = table.concat(lines, "\n", 1, license):lower()
  local top = license > 5 and license < #lines and (text:find("copyright") or text:find("license")) and license + 1 or 1
  vim.api.nvim_win_call(ctx.win, function() vim.fn.winrestview({ lnum = top, topline = top, col = 0 }) end)
end

-- Next to the preview, the tree is as wide as its longest name when the preview opens, or as the mouse left it. Neovim
-- keeps global variables in capitals between sessions
local fitted

local function names_width(picker)
  local width = 32
  for item in picker:iter() do
    local depth, parent = 0, item.parent
    while parent do
      depth, parent = depth + 1, parent.parent
    end
    local name = vim.fn.strdisplaywidth(vim.fs.basename(item.file))
    width = math.max(width, 2 * depth + name + 8) -- with the icon and the git status
  end
  return width
end

local function tree_width()
  local picker = Snacks.picker.get({ source = "explorer" })[1]
  if not picker or picker.layout:is_hidden("preview") then
    fitted = nil
    return 0 -- all of it
  end
  local total = vim.api.nvim_win_get_width(picker.layout.root.win)
  if vim.g.EXPLORER_WIDTH then return math.max(12, math.min(vim.g.EXPLORER_WIDTH, total - 20)) end
  fitted = fitted or names_width(picker)
  return math.min(fitted, math.floor(total / 2))
end

-- The line between the tree and the preview: drag it to resize them, double-click it to fit the names again
local dragging = false

local function on_line()
  local picker = Snacks.picker.get({ source = "explorer" })[1]
  local preview = picker and picker.preview.win
  if not (preview and preview:valid() and preview.opts.border == "left") then return end
  local mouse, line = vim.fn.getmousepos(), vim.fn.win_screenpos(preview.win)
  local row = mouse.screenrow - line[1]
  return mouse.screencol == line[2] and row >= 0 and row < vim.api.nvim_win_get_height(preview.win)
end

local function resize(width)
  vim.g.EXPLORER_WIDTH = width
  local picker = Snacks.picker.get({ source = "explorer" })[1]
  if picker then picker.layout:update() end
end

local function mouse(key, action)
  return { key, function() return action() and "" or key end, expr = true, mode = { "n", "i" } }
end
local mouse_keys = {
  line_press = mouse("<LeftMouse>", function()
    dragging = on_line()
    return dragging
  end),
  line_drag = mouse("<LeftDrag>", function()
    if not dragging then return end
    local column = vim.fn.getmousepos().screencol
    vim.schedule(function()
      local picker = Snacks.picker.get({ source = "explorer" })[1]
      if picker then resize(column - vim.fn.win_screenpos(picker.list.win.win)[2]) end
    end)
    return true
  end),
  line_release = mouse("<LeftRelease>", function()
    local was = dragging
    dragging = false
    return was
  end),
}
local list_keys = vim.tbl_extend("force", mouse_keys, {
  ["<2-LeftMouse>"] = "line_fit_or_confirm",
  ["<Left>"] = "explorer_close", -- as h and l
  ["<Right>"] = "confirm",
})

return {
  source = {
    auto_close = true,
    hidden = true,
    ignored = true,
    preview = preview_after_license,
    icons = { tree = { middle = "│ " } }, -- only the last file of a folder has a branch
    actions = {
      line_fit_or_confirm = function(picker)
        if on_line() then resize(nil) else picker:action("confirm") end
      end,
    },
    win = { list = { keys = list_keys }, input = { keys = mouse_keys }, preview = { keys = mouse_keys } },
  },
  popup = {
    preview = false,
    hidden = { "input" }, -- until / or i
    layout = {
      box = "horizontal",
      width = 0.8,
      min_width = 120,
      height = 0.8,
      border = true,
      title = "{title} {flags}",
      {
        box = "vertical",
        width = tree_width,
        { win = "input", height = 1, border = "bottom" },
        { win = "list", border = "none" },
      },
      { win = "preview", border = "left" },
    },
  },
}
