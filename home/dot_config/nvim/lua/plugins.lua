-- The plugins, at the revisions in nvim-pack-lock.json. To update them: :lua vim.pack.update(), read the changes, :write
-- to accept them, and then chezmoi re-add ~/.config/nvim/nvim-pack-lock.json
vim.pack.add(vim.tbl_map(function(name) return "https://github.com/" .. name end, {
  "folke/snacks.nvim", -- search, explorer and start screen
  "nvim-mini/mini.diff", -- the lines that changed since the last commit
  "nvim-mini/mini.icons",
  "nvim-mini/mini.tabline", -- the open buffers, at the top
  "lunacookies/vim-colors-xcode",
  "nachovizzo/committia.vim", -- the diff next to the commit message
  "christoomey/vim-tmux-navigator",
  "tpope/vim-surround",
  "tpope/vim-fugitive",
  "tpope/vim-sleuth", -- indents like the rest of the file
  "lambdalisue/vim-suda", -- :SudaWrite
}))

-- The colors of Ghostty's Xcode hc themes. xcodehc is light or dark as the terminal's background
vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "xcode*",
  callback = function()
    -- What the language servers know, in the colors the theme has for it
    for group, link in pairs({
      ["@lsp.type.namespace"] = "Normal",
      ["@lsp.type.macro"] = "PreProc",
      ["@lsp.type.method"] = "LocalFunc",
      ["@lsp.typemod.variable.declaration"] = "IdentifierDef",
      ["@lsp.typemod.parameter.declaration"] = "IdentifierDef",
      ["@lsp.typemod.property.declaration"] = "IdentifierDef",
      ["@lsp.typemod.function.declaration"] = "FunctionDef",
      ["@lsp.typemod.method.declaration"] = "FunctionDef",
      ["@lsp.typemod.class.declaration"] = "Typedef",
      ["@variable"] = "Normal",
      -- Shell scripts have no language server. In the colors of VS Code, with after/syntax/sh.vim
      shStatement = "LibraryFunc",
      shCommand = "LibraryFunc",
      shOption = "LibraryFunc",
      shLoop = "Statement",
      shFunctionOne = "FunctionDef",
      shDeref = "Special",
      shCmdSubRegion = "Normal",
      shQuote = "String",
      shTestOpr = "Operator",
      shRange = "Normal",
      zshCommands = "LibraryFunc",
      zshSwitches = "LibraryFunc",
      zshDereferencing = "Special",
      zshVariableDef = "Special",
      NormalFloat = "Pmenu",
      -- The explorer and the searches look like the editor. The theme's gray for hidden files is too dark to read
      SnacksPicker = "Normal",
      SnacksPickerBorder = "Comment",
      SnacksPickerPathHidden = "Comment",
      SnacksPickerPathIgnored = "Comment",
      SnacksPickerDir = "Comment",
      SnacksPickerDirectory = "MiniIconsAzure", -- as the icons of folders
      SnacksPickerTotals = "Comment",
    }) do
      vim.api.nvim_set_hl(0, group, { link = link })
    end
    -- Problems have a wavy line under the text, as in VS Code
    for kind, color in pairs({ Error = "ErrorMsg", Warn = "WarningMsg", Info = "Directory" }) do
      local line = vim.api.nvim_get_hl(0, { name = color, link = false }).fg
      vim.api.nvim_set_hl(0, "DiagnosticUnderline" .. kind, { undercurl = true, sp = line })
    end
    for kind, color in pairs({ Add = "Special", Change = "Signify", Delete = "ErrorMsg" }) do
      vim.api.nvim_set_hl(0, "MiniDiffSign" .. kind, { link = color })
    end
    -- The current tab is part of the editor, and the others of the bar, in gray
    local bar = vim.api.nvim_get_hl(0, { name = "TabLineFill", link = false })
    local gray = vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg
    vim.api.nvim_set_hl(0, "TabSide", { fg = vim.api.nvim_get_hl(0, { name = "Normal" }).bg, bg = bar.bg })
    for _, kind in ipairs({ "", "Modified" }) do
      vim.api.nvim_set_hl(0, "MiniTabline" .. kind .. "Current", { link = "Normal" })
      vim.api.nvim_set_hl(0, "MiniTabline" .. kind .. "Visible", { link = "Normal" })
      vim.api.nvim_set_hl(0, "MiniTabline" .. kind .. "Hidden", { fg = gray, bg = bar.bg })
    end
    vim.api.nvim_set_hl(0, "MiniTablineFill", { link = "TabLineFill" })
    -- The bar between a window and the one below it has the color of the one with the tabs
    vim.api.nvim_set_hl(0, "StatusLine", { fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg, bg = bar.bg })
  end,
})
vim.cmd.colorscheme("xcodehc")
require("mini.icons").setup()
require("tabs")
require("changes")

local explorer = require("explorer")
local up_and_down = { ["<C-j>"] = { "list_down", mode = { "i", "n" } }, ["<C-k>"] = { "list_up", mode = { "i", "n" } } }
require("snacks").setup({
  picker = {
    win = { input = { keys = { ["<Esc>"] = { "close", mode = { "i", "n" } } } } },
    sources = {
      -- rg and not fd, because it leaves out what is in ~/.rgignore
      files = { cmd = "rg", layout = { preset = "vertical", hidden = { "preview" }, layout = { width = 0.8 } } },
      explorer = explorer.source,
    },
  },
  explorer = {},
  dashboard = {
    preset = {
      keys = {
        { icon = " ", key = "f", desc = "Files", action = function() Snacks.picker.files() end },
        { icon = " ", key = "e", desc = "Config", action = ":edit $MYVIMRC" },
        { icon = " ", key = "o", desc = "Last file", action = ":edit #<1" },
      },
    },
    sections = {
      { section = "header" },
      { section = "keys", padding = 1 },
      { icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1 },
      { icon = " ", title = "Recent files", section = "recent_files", indent = 2, limit = 10 },
    },
  },
})

local map = vim.keymap.set
map("n", "<C-p>", function() Snacks.picker.files() end)
map("n", "<leader>o", function() Snacks.picker.files() end)
map("n", "<leader>t", function() Snacks.terminal.toggle() end) -- at the bottom. Esc Esc and then the same key hides it
map({ "n", "x" }, "<leader>p", function() Snacks.picker.commands() end)
for _, key in ipairs({ "<leader>ag", "<leader>F" }) do
  map("n", key, function() Snacks.picker.grep_word({ focus = "list" }) end)
  map("x", key, function() -- the selected text, which can be a part of a word
    Snacks.picker.grep({ focus = "list", live = false, regex = false, search = function(picker) return picker:word() end })
  end)
end
map("n", "<leader>m", function() Snacks.explorer() end)
map("n", "<leader>b", function() Snacks.explorer() end) -- the side bar on the left, as in VS Code
map("n", "<leader>B", function() Snacks.picker.buffers({ focus = "list", layout = "sidebar" }) end)
map("n", "<leader><Space>", function() Snacks.explorer({ auto_close = true, jump = { close = true }, layout = explorer.popup }) end)

require("zen")
