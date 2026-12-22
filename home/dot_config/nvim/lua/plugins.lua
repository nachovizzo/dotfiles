-- The plugins, at the revisions in nvim-pack-lock.json. To update them: :lua vim.pack.update(), read the changes, :write
-- to accept them, and then chezmoi re-add ~/.config/nvim/nvim-pack-lock.json
vim.pack.add(vim.tbl_map(function(name) return "https://github.com/" .. name end, {
  "folke/snacks.nvim", -- search, explorer, start screen and zen mode
  "nvim-mini/mini.icons",
  "nvim-mini/mini.tabline", -- the open buffers, at the top
  "nachovizzo/committia.vim", -- the diff next to the commit message
  "christoomey/vim-tmux-navigator",
  "tpope/vim-surround",
  "tpope/vim-fugitive",
  "tpope/vim-sleuth", -- indents like the rest of the file
  "lambdalisue/vim-suda", -- :SudaWrite
}))

-- Comes with Neovim, and Ghostty has the same one. Its line numbers are too dark, its variables all pink,
-- and const and namespace look like types
vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "catppuccin",
  callback = function()
    vim.api.nvim_set_hl(0, "LineNr", { link = "NonText" })
    vim.api.nvim_set_hl(0, "@variable", { link = "Normal" })
    vim.api.nvim_set_hl(0, "StorageClass", { link = "Statement" })
    vim.api.nvim_set_hl(0, "cStructure", { link = "Statement" })
    vim.api.nvim_set_hl(0, "cppStructure", { link = "Statement" })
    vim.api.nvim_set_hl(0, "@lsp.type.parameter", { link = "Identifier" })
  end,
})
vim.cmd.colorscheme("catppuccin")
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
