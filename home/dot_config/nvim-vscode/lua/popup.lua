-- A motion that leaves the popup for an editor behind it, such as Ctrl+o, closes the popup. The popup is always the last
-- group of editors, and closing it does nothing when there is none.
-- And it shows one file at a time: the one before closes, unless it has changes. With two, VS Code always shows tabs
local CODE = [[
  globalThis.popup?.dispose(); // from before Neovim was restarted
  globalThis.popup = vscode.window.onDidChangeActiveTextEditor(async (editor) => {
    const { all } = vscode.window.tabGroups;
    if (editor?.viewColumn < all.length) return vscode.commands.executeCommand('workbench.action.closeModalEditor');
    if (!editor || all.length === 1) return;
    // The layout is the one of the popup when it has the focus: a single group. If not, this is a split of the window
    const { groups } = await vscode.commands.executeCommand('vscode.getEditorLayout');
    if (groups.length > 1 || groups[0].groups) return;
    const { tabs } = vscode.window.tabGroups.activeTabGroup;
    await vscode.window.tabGroups.close(tabs.filter((tab) => !tab.isActive && !tab.isDirty && tab.input instanceof vscode.TabInputText), true);
  });
]]

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function() require("vscode").eval_async(CODE) end,
})

-- Enter in the inline list of gr, from keybindings.json, which first moves the focus to the code next to the list. VS Code
-- opens the file as a permanent tab, next to the one in the popup. This opens it as a preview, which replaces that one
local OPEN_REFERENCE = [[
  const { document, selection: { active } } = vscode.window.activeTextEditor;
  const start = { startLineNumber: active.line + 1, startColumn: active.character + 1 };
  await vscode.commands.executeCommand('closeReferenceSearch');
  await vscode.commands.executeCommand('_workbench.open', document.uri, [-1, { selection: start, selectionSource: 'code.jump' }]);
]]

return { open_reference = function() require("vscode").eval_async(OPEN_REFERENCE) end }
