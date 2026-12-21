-- Language servers, completion and formatting
local map, autocmd = vim.keymap.set, vim.api.nvim_create_autocmd

local servers = {
  clangd = {
    cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu", "--log=error" },
    filetypes = { "c", "cpp", "cuda" },
    root_markers = { "compile_commands.json", ".clangd", ".git" },
  },
  ruff = {
    cmd = { "ruff", "server" },
    filetypes = { "python" },
    root_markers = { "ruff.toml", ".ruff.toml", "pyproject.toml", ".git" },
    init_options = {
      settings = {
        -- For projects without a configuration of their own
        lineLength = 100,
        configurationPreference = "filesystemFirst",
        codeAction = { disableRuleComment = { enable = false } }, -- a fix is not a noqa comment
      },
    },
  },
  ty = { cmd = { "ty", "server" }, filetypes = { "python" }, root_markers = { "ty.toml", "pyproject.toml", ".git" } },
  neocmakelsp = {
    cmd = { "neocmakelsp", "stdio" },
    filetypes = { "cmake" },
    root_markers = { ".git" },
    init_options = { format = { enable = true }, lint = { enable = false } },
  },
  lua_ls = {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { ".luarc.json", ".git" },
    -- Knows Neovim's functions
    settings = { Lua = { runtime = { version = "LuaJIT" }, workspace = { library = { vim.env.VIMRUNTIME } } } },
  },
  rumdl = {
    cmd = { "rumdl", "server", "--config", "MD013.enabled = false" },
    filetypes = { "markdown" },
    root_markers = { ".rumdl.toml", ".git" },
  },
}
for name, server in pairs(servers) do
  vim.lsp.config(name, server)
end
vim.lsp.enable(vim.tbl_keys(servers))

local function supports(method)
  return next(vim.lsp.get_clients({ bufnr = 0, method = "textDocument/" .. method })) ~= nil
end

local function float() -- the window with a signature, a hover or a diagnostic
  local window = vim.b.lsp_floating_preview
  return window and vim.api.nvim_win_is_valid(window) and window
end

-- When the cursor stays: the other uses of the symbol, and the problem under it
vim.diagnostic.config({
  severity_sort = true,
  signs = { text = { [vim.diagnostic.severity.ERROR] = ">>", [vim.diagnostic.severity.WARN] = "⚠" } },
})
autocmd("CursorHold", {
  callback = function()
    if supports("documentHighlight") then vim.lsp.buf.document_highlight() end
    if not float() then vim.diagnostic.open_float({ scope = "cursor", focusable = false }) end
  end,
})
autocmd({ "CursorMoved", "InsertEnter" }, { callback = function() vim.lsp.buf.clear_references() end })

-- Completion at every letter, not only where the server asks for it (. and ::). The first one is selected, Tab goes to
-- the next, and Enter accepts. Tab also goes to the next parameter
vim.o.completeopt = "menuone,noinsert,fuzzy,popup"
vim.opt.shortmess:append("c")
autocmd("LspAttach", {
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if not client:supports_method("textDocument/completion") then return end
    local provider = client.server_capabilities.completionProvider
    local letters = vim.split("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_", "")
    provider.triggerCharacters = vim.list_extend(letters, provider.triggerCharacters or {})
    vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true, commit_characters = false })
  end,
})
map("i", "<Tab>", function()
  if vim.snippet.active({ direction = 1 }) then return "<Cmd>lua vim.snippet.jump(1)<CR>" end
  if vim.fn.pumvisible() == 1 then return "<C-n>" end
  local before = vim.api.nvim_get_current_line():sub(1, vim.fn.col(".") - 1)
  return before:find("%S$") and "<Cmd>lua vim.lsp.completion.get()<CR>" or "<Tab>"
end, { expr = true })
map("i", "<S-Tab>", "pumvisible() ? '<C-p>' : '<C-h>'", { expr = true })
map("i", "<CR>", function()
  if vim.fn.pumvisible() == 1 then return "<C-y>" end
  local column = vim.fn.col(".")
  local inside = vim.list_contains({ "()", "[]", "{}" }, vim.api.nvim_get_current_line():sub(column - 1, column))
  return "<C-g>u<CR>" .. (inside and "<C-o>O" or "")
end, { expr = true })

-- The parameters of a function while typing them, up to the closing )
local function signature()
  vim.lsp.buf.signature_help({ silent = true, focusable = false, anchor_bias = "above", close_events = { "InsertLeave" } })
end
autocmd("InsertCharPre", { callback = function()
  if vim.v.char:find("[(),]") then vim.schedule(signature) end
end })
autocmd("ModeChanged", { pattern = "*:s", callback = signature }) -- the next parameter
autocmd("CursorMovedI", { callback = function()
  if float() and vim.fn.searchpair("(", "", ")", "bnW") == 0 then vim.api.nvim_win_close(float(), true) end
end })

local function pick(what)
  return function() Snacks.picker["lsp_" .. what]() end
end
map("n", "gd", function()
  if supports("definition") then return Snacks.picker.lsp_definitions() end
  vim.cmd.normal({ vim.keycode("<C-]>"), bang = true })
end)
map("n", "gy", pick("type_definitions"))
map("n", "gi", pick("implementations"))
map("n", "gr", pick("references"))
map("n", "gh", function() -- header or source
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0, name = "clangd" })) do
    client:request("textDocument/switchSourceHeader", { uri = vim.uri_from_bufnr(0) }, function(_, uri)
      if uri then vim.cmd.edit(vim.uri_to_fname(uri)) else vim.notify("There is no header or source for this file") end
    end)
  end
end)
map("n", "g[", function() vim.diagnostic.jump({ count = -1 }) end)
map("n", "<leader>g]", function() vim.diagnostic.jump({ count = 1 }) end)
map("n", "<leader>R", vim.lsp.buf.rename)
map("n", "<leader>cf", function() -- the first fix for this line
  local line, seen = vim.fn.line("."), 0
  vim.lsp.buf.code_action({
    context = { only = { "quickfix" } },
    range = { start = { line, 0 }, ["end"] = { line, vim.fn.col("$") - 1 } },
    filter = function()
      seen = seen + 1
      return seen == 1
    end,
    apply = true,
  })
end)
map("n", "<leader>ce", "<Cmd>lsp enable<CR>")
map("n", "<leader>cd", "<Cmd>lsp disable<CR>")
map("n", "<leader>cr", "<Cmd>lsp restart<CR>")
map("n", "<leader>ct", function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end)

-- Formatting. These go through a command, and the other languages through their server
local function shfmt()
  return { "shfmt", "-ci", "-i", vim.bo.expandtab and vim.fn.shiftwidth() or 0, "--filename", vim.fn.expand("%") }
end
local formatters = {
  sh = shfmt,
  zsh = shfmt,
  json = function() return { "jq", "--indent", vim.fn.shiftwidth(), "." } end,
}

local function organize_imports()
  local ruff = vim.lsp.get_clients({ bufnr = 0, name = "ruff" })[1]
  if not ruff then return vim.notify("Only Python files have imports to organize", vim.log.levels.WARN) end
  local file = { uri = vim.uri_from_bufnr(0), version = vim.b.changedtick }
  ruff:request_sync("workspace/executeCommand", { command = "ruff.applyOrganizeImports", arguments = { file } })
end

local function format() -- the file, or the selected lines
  local filetype, range = vim.bo.filetype, nil
  local first, last = 1, vim.fn.line("$")
  if vim.fn.mode():find("[vV\22]") then
    first, last = unpack(vim.fn.sort({ vim.fn.line("v"), vim.fn.line(".") }, "n"))
    range = { start = { first, 0 }, ["end"] = { last, #vim.fn.getline(last) } }
    vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
  end
  if formatters[filetype] then
    local result = vim.system(formatters[filetype](), { stdin = vim.fn.getline(first, last) }):wait()
    if result.code ~= 0 then return vim.notify(result.stderr, vim.log.levels.ERROR) end
    local view = vim.fn.winsaveview()
    vim.api.nvim_buf_set_lines(0, first - 1, last, true, vim.split(result.stdout, "\n", { trimempty = true }))
    vim.fn.winrestview(view)
  elseif supports(range and "rangeFormatting" or "formatting") then
    if filetype == "python" and not range then organize_imports() end
    vim.lsp.buf.format({ range = range })
  else
    vim.notify("There is no formatter for " .. (filetype ~= "" and filetype or "this file"), vim.log.levels.WARN)
  end
end
map({ "n", "x" }, "<leader>f", format)
vim.api.nvim_create_user_command("Format", format, {})
vim.api.nvim_create_user_command("OR", organize_imports, {})
