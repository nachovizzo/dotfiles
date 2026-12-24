-- Shows or hides the lines around the editor, the side bars and the panel, and remembers it for the next windows.
--
-- VS Code only has colors for them in its settings, and changing those from here would remove the comments next to it. So
-- this uses the same trick as full_selection.lua: CSS nested in a decoration.
local HIDE = [[
  globalThis.lines?.dispose();
  const css = ['surface', 'editor', 'modernPanel', 'modernSideBar', 'modernActivityBar']
    .map((part) => `--vscode-${part}-border: transparent !important;`).join(' ');
  globalThis.lines = vscode.window.createTextEditorDecorationType({
    textDecoration: `none; .monaco-workbench:not(&, #none) { ${css} }`,
  });
]]

local function update() require("vscode").eval_async(vim.g.HIDE_LINES == 1 and HIDE or "globalThis.lines?.dispose();") end

vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = update })

return {
  toggle = function()
    vim.g.HIDE_LINES = vim.g.HIDE_LINES == 1 and 0 or 1
    vim.cmd.wshada()
    update()
  end,
}
