-- The plugins, at the revisions in nvim-pack-lock.json. To update them: :lua vim.pack.update(), read the changes, :write
-- to accept them, and then chezmoi re-add ~/.config/nvim/nvim-pack-lock.json
vim.pack.add(vim.tbl_map(function(name) return "https://github.com/" .. name end, {
  "folke/snacks.nvim", -- search, explorer, start screen and zen mode
  "nvim-mini/mini.icons",
  "nvim-mini/mini.tabline", -- the open buffers, at the top
  "lunacookies/vim-colors-xcode",
  "lunacookies/vim-rust-syntax-ext", -- the rest of its colors in Rust
  "nachovizzo/committia.vim", -- the diff next to the commit message
  "christoomey/vim-tmux-navigator",
  "tpope/vim-surround",
  "tpope/vim-fugitive",
  "tpope/vim-sleuth", -- indents like the rest of the file
  "lambdalisue/vim-suda", -- :SudaWrite
}))

-- The colors of Ghostty's Xcode themes. xcode is light or dark as the terminal's background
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
      -- Rust as in the pictures of the theme, which are older than its rules
      rsUserIdent = "Normal",
      rsUserMethod = "LocalFunc",
      rsUserFunc = "LibraryFunc",
      NormalFloat = "Pmenu",
    }) do
      vim.api.nvim_set_hl(0, group, { link = link })
    end
  end,
})
vim.cmd.colorscheme("xcode")
-- High contrast when the terminal's background is the one of Xcode Dark hc. Neovim asks for it at each change, and this
-- once more at the start, when its own answer came before this
vim.api.nvim_create_autocmd("TermResponse", {
  nested = true,
  callback = function(event)
    local background = event.data.sequence:match("^\27%]11;rgb:([%x/]+)")
    local theme = background == "1f1f/1f1f/2424" and "xcodehc" or "xcode"
    if background and vim.g.colors_name ~= theme then vim.cmd.colorscheme(theme) end
  end,
})
vim.api.nvim_ui_send("\27]11;?\7")
require("mini.icons").setup()
require("mini.tabline").setup()

local up_and_down = { ["<C-j>"] = { "list_down", mode = { "i", "n" } }, ["<C-k>"] = { "list_up", mode = { "i", "n" } } }
require("snacks").setup({
  picker = {
    win = { input = { keys = { ["<Esc>"] = { "close", mode = { "i", "n" } } } } },
    sources = {
      -- rg and not fd, because it leaves out what is in ~/.rgignore
      files = { cmd = "rg", layout = { preset = "vertical", hidden = { "preview" }, layout = { width = 0.8 } } },
      explorer = { auto_close = true, hidden = true, ignored = true },
    },
  },
  explorer = {},
  zen = { win = { width = 94 }, toggles = {} },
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
map("n", "<leader>a", function() Snacks.picker.grep_word({ focus = "list" }) end)
map("n", "<leader>Ag", function() Snacks.picker.grep() end)
map("n", "<leader>m", function() Snacks.explorer() end)
map("n", "<leader>b", function() Snacks.picker.buffers({ focus = "list", layout = "sidebar" }) end)
map("n", "<leader><Space>", function() Snacks.explorer({ layout = "default" }) end)

map("n", "Z", function() Snacks.zen() end)
-- Also without tmux's other panes and its bar
map("n", "<leader>z", function()
  local function tmux(status)
    if vim.env.TMUX then vim.system({ "tmux", "resize-pane", "-Z", ";", "set", "status", status }) end
  end
  Snacks.zen({ on_open = function() tmux("off") end, on_close = function() tmux("on") end })
end)
