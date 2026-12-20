-- u and <C-r> use VS Code's undo history, the same one as Cmd+z. Neovim has its own, but the extension starts it
-- from scratch each time VS Code closes and reopens a file, while VS Code remembers its own.
local vscode = require('vscode')

-- VS Code also restores the selection, which the extension turns into visual mode, where the next u would make the
-- text lowercase. So leave just the cursor.
local code = [[
  for (let i = 0; i < args.count; i++) await vscode.commands.executeCommand(args.command);
  const editor = vscode.window.activeTextEditor;
  if (editor && editor.selections.some((s) => !s.isEmpty)) {
    const { start } = editor.selection;
    editor.selection = new vscode.Selection(start, start);
  }
]]

local function map(lhs, command)
  vim.keymap.set('n', lhs, function()
    vscode.eval(code, { args = { command = command, count = vim.v.count1 } })
  end, { silent = true, desc = 'VS Code: ' .. command })
end

map('u', 'undo')
map('<C-r>', 'redo')

-- The extension sends Neovim's changes without undo stops, so VS Code would undo several of them (dd, dd, dd) at
-- once. There is no command just to add a stop, but cursorMove adds one before it moves, and -1 folded lines is
-- no move at all (0 would count as 1).
vim.api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave' }, {
  group = vim.api.nvim_create_augroup('vscode_undo_stops', {}),
  callback = function()
    vscode.action('cursorMove', { args = { { to = 'down', by = 'foldedLine', value = -1, noHistory = true } } })
  end,
})
