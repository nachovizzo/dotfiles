-- Zen mode has the compact layout, without the box around the text, and hides the problems: no wavy lines, faded or
-- crossed out code, light bulbs or messages. problems() shows or hides them, in zen mode or not.
--
-- Extensions are not told about zen mode, but they are about the line numbers, which it hides. That also works when
-- something else than our keys starts or ends it. The layout is a setting, so it changes in all windows.
--
-- VS Code can only hide the problems in its settings, for all windows. So this uses the same trick as
-- full_selection.lua: CSS nested in a decoration. The language servers do not notice.
local CODE = [[
  globalThis.zen?.dispose(); // from before Neovim was restarted
  const rule = (selector, css) => `.monaco-workbench .monaco-editor ${selector}:not(&, #none) { ${css} }`;
  const css = [
    'none;',
    rule(':is(.squiggly-error, .squiggly-warning, .squiggly-info, .squiggly-hint, .squiggly-unnecessary)', 'display: none !important;'),
    rule('.squiggly-inline-unnecessary', 'opacity: 1 !important;'),
    rule('.squiggly-inline-deprecated', 'text-decoration: none !important;'),
    rule(':is(.lightBulbWidget, .monaco-hover:has(.marker))', 'display: none !important;'),
  ].join(' ');
  let style;
  const hide = (on) => {
    style?.dispose();
    style = on ? vscode.window.createTextEditorDecorationType({ textDecoration: css }) : undefined;
  };
  let active = false;
  let hiddenBefore = false;
  const update = ({ viewColumn, options }) => {
    const on = options.lineNumbers === vscode.TextEditorLineNumbersStyle.Off;
    if (!viewColumn || on === active) return; // no column: not a file, but for example the output panel
    active = on;
    if (on) hiddenBefore = !!style;
    hide(on || hiddenBefore);
    vscode.workspace.getConfiguration('window').update('density.layout', on ? 'compact' : undefined, true);
  };
  const listener = vscode.window.onDidChangeTextEditorOptions(({ textEditor }) => update(textEditor));
  globalThis.zen = {
    problems: () => hide(!style),
    dispose() {
      listener.dispose();
      hide(false);
    },
  };
  if (vscode.window.activeTextEditor) update(vscode.window.activeTextEditor);
]]

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function() require("vscode").eval_async(CODE) end,
})

return { problems = function() require("vscode").eval_async("globalThis.zen?.problems();") end }
