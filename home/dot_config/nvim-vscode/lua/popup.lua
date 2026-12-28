-- A motion that leaves the popup for an editor behind it, such as Ctrl+o, closes the popup. The popup is always the last
-- group of editors, and closing it does nothing when there is none
local CODE = [[
  globalThis.popup?.dispose(); // from before Neovim was restarted
  globalThis.popup = vscode.window.onDidChangeActiveTextEditor((editor) => {
    if (editor?.viewColumn < vscode.window.tabGroups.all.length) vscode.commands.executeCommand('workbench.action.closeModalEditor');
  });
]]

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function() require("vscode").eval_async(CODE) end,
})
