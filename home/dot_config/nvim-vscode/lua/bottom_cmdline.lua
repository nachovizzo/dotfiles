-- Shows the command line (: / ? and input prompts) in VS Code's status bar, where -- INSERT -- appears,
-- instead of the extension's popup. The editor keeps the focus, and the keys go to Neovim from there.
--
-- A vim.ui_attach() callback that returns true keeps an event from the extension, so it never opens the
-- popup. Neovim does not document that: if it ever changes, the popup comes back.
--
-- The mode, the pending keys and the messages are drawn here too: the extension would show them next to
-- the command line, and keeps them for too long. Messages still reach its output panel, so settings.json
-- leaves "msg" out of vscode-neovim.statusLineItems.
local CURSOR = "▏"
local MAX_ITEMS = 8 -- completions shown at once
local MESSAGE_MS = 3000 -- how long a message stays

local line -- { prefix, text, cursor offset }, nil when it is closed
local items, selected = {}, -1
local mode, keys = "", "" -- "-- INSERT --" or "recording @q", and 2d
local message = ""
local prompting = false -- the message is a question, and the command line has its choices
local same_batch = false -- more messages of the same command may follow
local timer = assert(vim.uv.new_timer())

-- Status bar texts collapse spaces, and read $(name) as an icon
local function escape(text)
  return (text:gsub("%$%(", "$\u{200b}("):gsub("%s", "\u{a0}"))
end

local function completions()
  if #items == 0 then
    return ""
  end
  local first = math.floor(math.max(selected, 0) / MAX_ITEMS) * MAX_ITEMS + 1
  local last = math.min(first + MAX_ITEMS - 1, #items)
  local shown = {}
  for i = first, last do
    shown[#shown + 1] = i == selected + 1 and "[" .. items[i] .. "]" or items[i]
  end
  return "    " .. (first > 1 and "< " or "") .. table.concat(shown, "  ") .. (last < #items and " >" or "")
end

local function draw()
  local parts = vim.tbl_filter(function(part)
    return part ~= ""
  end, { mode, keys, message })
  local text = escape(table.concat(parts, "  "))
  if line then
    local before, after = line.text:sub(1, line.pos), line.text:sub(line.pos + 1)
    text = escape((message ~= "" and message .. "  " or "") .. line.prefix .. before .. CURSOR .. after .. completions())
  end
  vim.rpcnotify(vim.g.vscode_channel, "vscode-neovim", "statusline", { text })
end

local function set_message(text)
  timer:stop()
  message, prompting = text, false
end

local function join(content)
  local text = ""
  for _, chunk in ipairs(content) do
    text = text .. chunk[2]
  end
  return text
end

local handlers = {
  cmdline_show = function(content, pos, firstc, prompt, indent)
    if not prompting then
      set_message("")
    end
    line = { prefix = firstc .. prompt .. (" "):rep(indent), text = join(content), pos = pos }
    draw()
    return true
  end,
  cmdline_pos = function(pos)
    if line then
      line.pos = pos
      draw()
    end
    return true
  end,
  cmdline_hide = function()
    line, items, selected, keys = nil, {}, -1, ""
    if prompting then
      set_message("")
    end
    draw()
    -- Not kept from the extension: it clears the previous message then
  end,
  msg_show = function(kind, content, replace_last)
    if kind == "return_prompt" or kind == "search_cmd" then
      return
    end
    local text = vim.trim(join(content))
    if kind == "search_count" then
      text = text:match("%[[^%]]*%]$") or text -- [1/5], without the pattern
    end
    if same_batch and not replace_last and message ~= "" then
      text = message .. "  " .. text
    end
    set_message(text)
    prompting = kind:find("confirm") ~= nil or kind == "number_prompt"
    if not prompting then
      timer:start(MESSAGE_MS, 0, function()
        set_message("")
        draw()
      end)
    end
    same_batch = true
    vim.schedule(function()
      same_batch = false
    end)
    draw()
  end,
  msg_showmode = function(content)
    mode = join(content)
    if mode ~= "" then
      set_message("")
    end
    draw()
    return true
  end,
  msg_showcmd = function(content)
    keys = join(content)
    draw()
    return true
  end,
  popupmenu_show = function(new_items, new_selected)
    if not line then
      return
    end
    items, selected = {}, new_selected
    for i, item in ipairs(new_items) do
      items[i] = item[1]
    end
    draw()
    return true
  end,
  popupmenu_select = function(new_selected)
    if not line then
      return
    end
    selected = new_selected
    draw()
    return true
  end,
  popupmenu_hide = function()
    if not line then
      return
    end
    items, selected = {}, -1
    draw()
    return true
  end,
}

local ui = { ext_cmdline = true, ext_popupmenu = true, ext_messages = true }
vim.ui_attach(vim.api.nvim_create_namespace("bottom_cmdline"), ui, function(event, ...)
  local handler = handlers[event]
  return handler and handler(...)
end)

-- Neovim does not always announce the end of a mode with msg_showmode
vim.api.nvim_create_autocmd("ModeChanged", {
  group = vim.api.nvim_create_augroup("bottom_cmdline", {}),
  pattern = "*:n",
  callback = function()
    local register = vim.fn.reg_recording()
    mode = register ~= "" and "recording @" .. register or ""
    draw()
  end,
})
