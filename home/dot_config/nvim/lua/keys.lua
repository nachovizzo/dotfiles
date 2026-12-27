-- The keys that Neovim and VS Code share, and at the end the ones that only Neovim has
local map = vim.keymap.set
local nx = { "n", "x" }

map("i", "jk", "<Esc>")
map("i", "kj", "<Esc>")

-- By the lines on the screen. With a count, by the lines of the file
map({ "n", "x", "o" }, "j", "v:count ? 'j' : 'gj'", { expr = true })
map({ "n", "x", "o" }, "k", "v:count ? 'k' : 'gk'", { expr = true })

-- Between splits, and in VS Code also to the side bars and the panel. In tmux, vim-tmux-navigator goes on to the next pane
for _, key in ipairs({ "h", "j", "k", "l" }) do
  map(nx, "<C-" .. key .. ">", "<C-w>" .. key, { remap = true })
  map("n", "<leader>" .. key, "<C-w>" .. key, { remap = true })
end

map(nx, "<leader>c", '"+y')
-- vv selects the line. Not a key for normal mode, because then v would wait for the next one
map("x", "v", "mode() == 'v' && getpos('v') == getpos('.') ? 'V' : 'v'", { expr = true })

-- Results in the middle of the screen. remap, because VS Code has its own zz
for _, key in ipairs({ "n", "N", "#", "g*", "g#" }) do
  map("n", key, key .. "zz", { remap = true })
end
-- Also the first one, after / and ?. Not a plain zz, because c/text would type it
map("c", "<CR>", function()
  return vim.fn.getcmdtype():find("[/?]") and "<CR><Cmd>normal zz<CR>" or "<CR>"
end, { expr = true })
-- While typing a search, the result is in the middle, and a typo stays at the last one. So do Esc, and Enter with a typo.
-- Ctrl-o goes back. In place of incsearch, which goes back to the start with every typo
local search = { "/", "\\?" }
local highlight = vim.api.nvim_create_namespace("search")
local start, found, typo
vim.api.nvim_create_autocmd("CmdlineEnter", { pattern = search, callback = function()
  start, found, typo = vim.fn.winsaveview(), nil, false
  vim.o.incsearch = false
end })
vim.api.nvim_create_autocmd("CmdlineChanged", { pattern = search, callback = function()
  local type = vim.fn.getcmdtype()
  local text = vim.fn.matchstr(vim.fn.getcmdline(), [[^\%(\\.\|[^\\]] .. type .. [[]\)*]]) -- without the /e of text/e
  local last = vim.fn.winsaveview()
  vim.fn.winrestview(start)
  local ok, line = pcall(vim.fn.search, text, type == "?" and "b" or "", 0, 500) -- fails while a \( is not complete
  typo = text ~= "" and not (ok and line > 0)
  if typo then
    vim.fn.winrestview(last)
  else
    vim.api.nvim_buf_clear_namespace(0, highlight, 0, -1)
    found = text ~= "" and text or nil
  end
  if found and not typo then
    local from, to = vim.fn.getpos("."), vim.fn.searchpos(text, "cenW")
    vim.hl.range(0, highlight, "IncSearch", { from[2] - 1, from[3] - 1 }, { to[1] - 1, to[2] - 1 }, { inclusive = true })
  elseif not found then
    vim.fn.winrestview(start)
  end
  -- Not zz: after a :normal in here, Neovim does not tell VS Code that the search ended
  local scrolloff = vim.o.scrolloff
  if found then vim.o.scrolloff = 999 end
  vim.cmd.redraw()
  vim.o.scrolloff = scrolloff
end })
vim.api.nvim_create_autocmd("CmdlineLeave", { pattern = search, callback = function()
  vim.o.incsearch = true
  vim.api.nvim_buf_clear_namespace(0, highlight, 0, -1)
  local result = vim.fn.winsaveview()
  vim.fn.winrestview(start)
  if not found or vim.fn.state("o") ~= "" then return end -- after d/text it does not stay
  if typo or vim.v.event.abort then
    vim.cmd("mark '")
    vim.fn.winrestview(result)
    vim.schedule(function() vim.fn.setreg("/", found) end) -- for n and N
  else
    vim.fn.winrestview({ topline = result.topline }) -- Enter searches from the start, without scrolling there
  end
end })
-- Highlights the word without moving
map("n", "*", [[<Cmd>let @/ = '\<' . expand('<cword>') . '\>' | set hlsearch<CR>]])
map(nx, "<leader><CR>", "<Cmd>set hlsearch!<CR>")

-- The selected text as a pattern, and its number of lines
local function selection()
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  local pattern = vim.fn.escape(table.concat(lines, "\n"), [[/\.*$^~[]]):gsub("\n", [[\n]]):gsub("<", "<lt>")
  return pattern, #lines
end
-- Replace it in the whole file. The command waits for the new text
map("x", "<leader>r", function() return "<Esc>:%s/" .. selection() .. "/" end, { expr = true })
-- Delete the lines that have it in the whole file
map("x", "D", function()
  local pattern, lines = selection()
  return ("<Esc>:%%g/%s/.,+%dd<CR>"):format(pattern, lines - 1)
end, { expr = true, silent = true })

-- gc, gr and Z act at once. The default keys that start with them would make them wait for the next one
for _, mode in ipairs(nx) do
  for _, default in ipairs(vim.api.nvim_get_keymap(mode)) do
    if default.lhs:find("^g[cr].") or default.lhs:find("^Z.") then vim.keymap.del(mode, default.lhs) end
  end
end
-- Comments the line, or the selected ones, and goes to the next
map("n", "gc", function() return require("vim._comment").operator() .. "_" end, { expr = true })

-- Wraps text at textwidth. By default the language server or VS Code formats it instead, which is what Space f is for
map(nx, "gq", "gw")
map("n", "gqq", "gww")

if vim.g.vscode then return end

map("n", "<C-s>", "<Cmd>w<CR>")
map("n", "<leader>w", "<Cmd>w<CR>")
map("n", "<leader>x", "<Cmd>x<CR>")
map("n", "<leader>q", "<Cmd>q!<CR>")
map("n", "Q", "<Cmd>bd<CR>")
map("n", "H", "<Cmd>bprevious<CR>")
map("n", "L", "<Cmd>bnext<CR>")
map(nx, "<leader>6", "<C-^>")

map(nx, "<leader>e", "<Cmd>e $MYVIMRC<CR>")
map("n", "<leader>r", "<Cmd>restart<CR>")

-- Dark or light, and the terminal too: it gets the theme's colors, also over SSH, until its window closes
local function switch_to(background)
  vim.o.background = background
  local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
  local colors = ("\27]10;#%06x\7\27]11;#%06x\7"):format(normal.fg, normal.bg)
  for i = 0, 15 do
    colors = colors .. ("\27]4;%d;%s\7"):format(i, vim.g["terminal_color_" .. i])
  end
  if vim.env.TMUX then -- through tmux to the terminal, which then tells tmux its new colors
    colors = "\27Ptmux;" .. (colors .. "\27]10;?\7\27]11;?\7"):gsub("\27", "\27\27") .. "\27\\"
  end
  vim.api.nvim_ui_send(colors)
end
map("n", "<leader>d", function() switch_to(vim.o.background == "dark" and "light" or "dark") end)
