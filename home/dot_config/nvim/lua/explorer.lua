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

-- Snacks puts capitals first. This is its Tree:walk with the order of Float Explorer
local Tree = require("snacks.explorer.tree")
local function sort_key(name)
  return (name:lower():gsub("[ _-]", { [" "] = "\1", ["_"] = "\2", ["-"] = "\3" }))
end
function Tree:walk(node, fn, opts)
  local abort = fn(node)
  if abort ~= nil then return abort end
  local children = vim.tbl_values(node.children)
  table.sort(children, function(a, b)
    if a.dir ~= b.dir then return a.dir end
    local x, y = sort_key(a.name), sort_key(b.name)
    if x ~= y then return x < y end
    return a.name < b.name
  end)
  for i, child in ipairs(children) do
    child.last = i == #children
    if child.dir and (child.open or (opts and opts.all)) then
      abort = self:walk(child, fn, opts)
    else
      abort = fn(child)
    end
    if abort then return true end
  end
  return false
end

-- The folder of the project has no row, as in Float Explorer: its name is the title, and its files are not indented
local function without_root(item, picker)
  local ret = Snacks.picker.format.file(item, picker)
  for _, part in ipairs(ret) do
    if part[2] == "SnacksPickerTree" then
      part[1] = vim.fn.strcharpart(part[1], 2)
      break
    end
  end
  -- mini.icons only knows the names of folders in lower case
  if item.dir and not item.open then
    local icon, color = MiniIcons.get("directory", vim.fs.basename(item.file):lower())
    for _, part in ipairs(ret) do
      if part.virtual then
        part[1], part[2] = Snacks.picker.util.align(icon, 2), color
        break
      end
    end
  end
  return ret
end

local function show_project(picker)
  picker.title = vim.fs.basename(picker:cwd())
  picker:update_titles()
end

-- Next to the preview, the tree is as wide as its longest name when the preview opens, or as the mouse left it. Neovim
-- keeps global variables in capitals between sessions
local fitted

local function names_width(picker)
  local width = 32
  for item in picker:iter() do
    local depth, parent = -1, item.parent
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
  if picker.list:count() > 0 then fitted = fitted or names_width(picker) end
  return math.min(fitted or 32, math.floor(total / 2))
end

-- When the popup opens with its preview, the names are not there yet
local function fit_when_loaded(picker)
  if fitted or vim.g.EXPLORER_WIDTH or picker.preview.main or picker.layout:is_hidden("preview") then return end
  if picker.list:count() > 0 then picker.layout:update() end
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
  ["h"] = "close_dir",
  ["<Left>"] = "close_dir", -- as h and l
  ["<Right>"] = { { "leave_preview", "confirm" } },
  ["l"] = { { "leave_preview", "confirm" } },
  ["<CR>"] = { { "leave_preview", "confirm" } },
  ["q"] = "close_preview_or_cancel",
  ["<Esc>"] = "close_preview_or_cancel",
  ["p"] = "remember_preview", -- as in VS Code
  ["P"] = "remember_preview",
})

local input_keys = vim.tbl_extend("force", mouse_keys, { ["<Esc>"] = { "close_search", mode = { "i", "n" } } })

local popup_layout = {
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
}

-- With the preview if it was open the last time. The search is hidden until / or i
local function popup()
  local hidden = vim.g.EXPLORER_PREVIEW == 1 and { "input" } or { "input", "preview" }
  return { hidden = hidden, layout = vim.deepcopy(popup_layout) }
end

-- The search shows only while it is used
local sidebar = {
  hidden = { "input" },
  auto_hide = { "input" },
  preview = { main = true, enabled = false },
  layout = {
    box = "vertical",
    position = "left",
    width = 40,
    min_width = 40,
    height = 0,
    backdrop = false,
    border = "none",
    {
      box = "vertical",
      border = { "", " ", "", "", "", "", "", "" }, -- only the title, without a line
      title = " {title}",
      title_pos = "left",
      { win = "input", height = 1, border = "bottom" },
      { win = "list", border = "none" },
    },
    { win = "preview" },
  },
}

-- The sidebar's preview is a window over the editor, as big as the popup
local function float_preview(picker)
  if not picker.preview.main then return end
  local win, size = picker.preview.win, popup_layout
  win.opts = vim.tbl_deep_extend("force", win.opts, {
    relative = "editor",
    width = size.width,
    min_width = size.min_width,
    height = size.height,
    border = true,
    title = "{preview}",
    wo = { winhighlight = picker.preview.winhl },
  })
  win.opts.win = nil
end

local function floats(picker)
  return picker.preview.main and picker.preview.win:valid()
end

return {
  source = {
    layout = sidebar,
    on_show = function(picker)
      fitted = nil
      float_preview(picker)
      show_project(picker)
    end,
    transform = function(item)
      item.hidden, item.ignored = nil, nil -- in the same colors as the others
      return item.parent ~= nil
    end,
    format = without_root,
    on_change = fit_when_loaded,
    hidden = true,
    ignored = true,
    git_status = false,
    diagnostics = false,
    preview = preview_after_license,
    icons = { tree = { middle = "│ " } }, -- only the last file of a folder has a branch
    actions = {
      -- Not the folder of the project, which would hide everything
      close_dir = function(picker, item)
        local dir = item and (item.dir and item.open and item.file or vim.fs.dirname(item.file))
        if dir and dir ~= picker:cwd() then picker:action("explorer_close") end
      end,
      remember_preview = function(picker)
        picker:toggle("preview")
        if not picker.preview.main then vim.g.EXPLORER_PREVIEW = picker.layout:is_hidden("preview") and 0 or 1 end
      end,
      leave_preview = function(picker, item)
        if floats(picker) and item and not item.dir then picker:toggle("preview", { enable = false }) end
      end,
      close_preview_or_cancel = function(picker)
        if floats(picker) then picker:toggle("preview", { enable = false }) else picker:action("cancel") end
      end,
      -- In the sidebar, only the search
      close_search = function(picker)
        if not picker.preview.main then return picker:close() end
        vim.cmd.stopinsert()
        picker.input:set("", "")
        picker:focus("list")
        picker:find()
      end,
      line_fit_or_confirm = function(picker)
        if on_line() then resize(nil) else picker:action("confirm") end
      end,
    },
    win = { list = { keys = list_keys }, input = { keys = input_keys }, preview = { keys = mouse_keys } },
  },
  popup = popup,
}
