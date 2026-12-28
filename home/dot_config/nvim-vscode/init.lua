-- Neovim inside VS Code. It shares the options and keys of ~/.config/nvim, and gives VS Code the keys that need a plugin
-- or a language server there. jk, kj and the Ctrl keys that reach Neovim are set in VS Code's settings.json
local vscode = require("vscode")
local nvim = vim.fs.dirname(vim.fn.stdpath("config")) .. "/nvim"
package.path = nvim .. "/lua/?.lua;" .. package.path
require("options")
require("keys")
-- Of its plugins, only the one that edits text
vim.opt.runtimepath:append(vim.fs.dirname(vim.fn.stdpath("data")) .. "/nvim/site/pack/core/opt/vim-surround")

vim.o.cmdheight = 2 -- the extension's default. With less, messages ask to press Enter

require("bottom_cmdline")
require("full_selection")
require("lines")
require("popup")
require("undo")
require("zen")

-- The extension sets the file type of settings.json twice, and the second time Neovim's jsonc.vim leaves this empty
vim.api.nvim_create_autocmd("FileType", { pattern = "jsonc", command = [[setlocal commentstring=//\ %s]] })

local function map(lhs, ...) -- a key to one or more of VS Code's commands
  local commands = { ... }
  vim.keymap.set("n", lhs, function()
    for _, command in ipairs(commands) do
      vscode.call(command)
    end
  end)
end

-- Only VS Code knows where a line wraps, so j and k need the extension's gj and gk. Not with a count or in a macro
for _, key in ipairs({ "j", "k" }) do
  local plain = "v:count || !empty(reg_recording() . reg_executing())"
  vim.keymap.set("n", key, ("%s ? '%s' : 'g%s'"):format(plain, key, key), { expr = true, remap = true })
  -- dj deletes up to the same column of the next line, like in the terminal
  vim.keymap.set("o", key, ("v:count ? '%s' : 'v%s'"):format(key, key), { expr = true })
end
vim.keymap.set("n", "<Down>", "j", { remap = true })
vim.keymap.set("n", "<Up>", "k", { remap = true })

-- Files
map("<C-s>", "workbench.action.files.save")
map("<leader>w", "workbench.action.files.save")
map("<leader>s", "workbench.action.files.save")
map("<leader>x", "workbench.action.files.save", "workbench.action.closeActiveEditor")
map("<leader>q", "workbench.action.closeActiveEditor") -- asks when there are changes
map("Q", "workbench.action.closeActiveEditor")
map("H", "workbench.action.previousEditor")
map("L", "workbench.action.nextEditor")
map("<leader>6", "workbench.action.quickOpenPreviousRecentlyUsedEditorInGroup", "workbench.action.acceptSelectedQuickOpenItem")
map("<leader>,", "workbench.action.openSettingsJson")
vim.keymap.set("n", "<leader>e", function() vim.fn.VSCodeExtensionNotify("open-file", vim.env.MYVIMRC, 0) end)
-- Also restarts Neovim, so it can not wait for an answer
vim.keymap.set("n", "<leader>r", function() vscode.action("workbench.action.reloadWindow") end)

-- Around the editor
map("<leader><Space>", "floatExplorer.toggle")
map("<leader>B", "workbench.action.showAllEditors")
map("<leader>b", "workbench.action.toggleSidebarVisibility")
map("<leader>m", "workbench.action.toggleAuxiliaryBar") -- the side bar on the right
map("<leader>M", "workbench.action.moveModalEditorToMain") -- from the popup to the main window
map("Z", "workbench.action.toggleZenMode")
map("<leader>z", "workbench.action.toggleZenMode")
vim.keymap.set("n", "<leader>-", require("lines").toggle) -- shows or hides the lines around the editor and the side bars
vim.keymap.set("n", "<leader>t", function() -- a terminal in a popup. commandsToSkipShell in settings.json lets Esc close it
  local popup = { viewColumn = -4 } -- VS Code's internal id for it, not part of its API
  vscode.action("workbench.action.createTerminalEditor", { args = { { location = popup } } })
end)
vim.keymap.set("n", "<leader>d", function() -- dark or light
  local dark = vscode.get_config("workbench.preferredDarkColorTheme")
  local light = vscode.get_config("workbench.preferredLightColorTheme")
  local theme = vscode.get_config("workbench.colorTheme") == dark and light or dark
  vscode.update_config("workbench.colorTheme", theme, "global")
end)

-- Search
local function word() -- the one under the cursor, or the selected text
  if vim.fn.mode() == "n" then return vim.fn.expand("<cword>") end
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  vim.cmd("normal! \27")
  return lines[1]
end
map("<C-p>", "workbench.action.quickOpen")
map("<leader>o", "workbench.action.quickOpen")
vim.keymap.set({ "n", "x" }, "<leader>p", function() vscode.action("workbench.action.showCommands") end)
vim.keymap.set({ "n", "x" }, "<leader>ag", function() -- in a popup. % is Quick Search
  vscode.action("workbench.action.quickOpen", { args = { "%" .. word() } })
end)
vim.keymap.set({ "n", "x" }, "<leader>F", function() -- in the side bar
  vscode.action("workbench.action.findInFiles", { args = { { query = word(), isRegex = false } } })
end)
-- zz with the line, because the extension's centers the one from before the last jump. Also while typing a search, and after
local function center() vscode.action("revealLine", { args = { { lineNumber = vim.fn.line(".") - 1, at = "center" } } }) end
vim.keymap.set({ "n", "x" }, "zz", center)
vim.api.nvim_create_autocmd({ "CmdlineChanged", "CmdlineLeave" }, { pattern = { "/", "\\?" }, callback = vim.schedule_wrap(center) })

-- Code. gd, gD, gO and K are the extension's
map("gh", "clangd.switchheadersource")
map("gy", "editor.action.goToTypeDefinition")
map("gi", "editor.action.goToImplementation")
map("gr", "editor.action.goToReferences")
map("g[", "editor.action.marker.prev")
map("g]", "editor.action.marker.next")
map("<leader>g]", "editor.action.marker.next")
map("<leader>R", "editor.action.rename")
map("<leader>cf", "editor.action.quickFix")
vim.keymap.set("n", "<leader>ct", require("zen").problems) -- shows or hides the problems
vim.keymap.set("n", "<leader>co", function() -- turns Copilot's suggestions while typing on or off
  local on = not vscode.get_config("editor.inlineSuggest.enabled")
  vscode.update_config("editor.inlineSuggest.enabled", on, "global")
  print("Copilot " .. (on and "on" or "off"))
end)
map("<leader>f", "editor.action.formatDocument")
vim.keymap.set("x", "<leader>f", function() vscode.action("editor.action.formatSelection") end)

-- AI, always in the side bar on the right. <leader>m hides it, and Ctrl+Cmd+c and Ctrl+Cmd+i in keybindings.json too
vim.keymap.set({ "n", "x" }, "<leader>aC", require("ai").new_claude)
vim.keymap.set({ "n", "x" }, "<leader>ac", function() -- Claude, with the selection
  local focus = { command = "claude-vscode.focus", args = "fromEditor" }
  vscode.action("runCommands", { args = { { commands = { "claudeVSCodeSidebarSecondary.focus", focus } } } })
end)
vim.keymap.set({ "n", "x" }, "<leader>aq", require("ai").copilot) -- Copilot, with the selection
vim.keymap.set({ "n", "x" }, "<leader>aQ", require("ai").new_copilot)
map("<leader>ay", "chatEditor.action.accept") -- keeps what Copilot changed in this file
map("<leader>an", "chatEditor.action.reject") -- undoes it
vim.keymap.set({ "n", "x" }, "<leader>i", function() vscode.action("inlineChat.start") end) -- Copilot changes the selection
