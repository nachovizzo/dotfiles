-- Tabs like bufferline in the terminal: the name of the current one in bold, and a close button on all.
--
-- VS Code has no settings for it. The CSS of a text decoration is not checked though, so this registers
-- one that is never used in a text, and nests the rules for the tabs in it. The :not(&) is what lets
-- them apply outside of the decoration, and the #id makes them win over VS Code's own rules. If VS Code
-- ever blocks this, the tabs just look like they do by default.
local CODE = [[
  const rule = (selector, css) => `${selector}:not(&, #none) { ${css} }`;
  globalThis.tabStyle?.dispose(); // from before Neovim was restarted
  globalThis.tabStyle = vscode.window.createTextEditorDecorationType({
    textDecoration: [
      'none;',
      rule('.editor-group-container.active > .title .tabs-container > .tab.active .label-name', 'font-weight: bold;'),
      rule('.editor-group-container > .title .tabs-container > .tab > .tab-actions', 'pointer-events: auto;'),
      rule('.editor-group-container > .title .tabs-container > .tab > .tab-actions .action-label', 'opacity: 1 !important;'),
    ].join(' '),
  });
]]

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    require("vscode").eval_async(CODE)
  end,
})
