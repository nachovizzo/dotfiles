-- Zen mode shows the code and the name of the file: the rest of the title bar is hidden, and it and the box around the
-- text have the color of the editor. It also hides the problems: no wavy lines, faded or crossed out code, light bulbs or
-- messages. problems() shows or hides them, in zen mode or not.
--
-- VS Code can only do this in its settings, for all windows, and the compact layout makes the text jump. So this uses
-- the same trick as full_selection.lua: CSS nested in a decoration. The language servers do not notice.
--
-- The CSS tells zen mode apart by the status bar, which it hides. Extensions are not told about zen mode, but they are
-- about the line numbers, which it also hides. That works when something else than our keys starts or ends it too.
local CODE = [[
  globalThis.zen?.dispose(); // from before Neovim was restarted
  const rule = (selector, css) => `.monaco-workbench .monaco-editor ${selector}:not(&, #none) { ${css} }`;
  const zen = (selector, css) => `.monaco-workbench.nostatusbar${selector}:not(&, #none) { ${css} }`;
  const plain = 'background: var(--vscode-editor-background) !important; border-color: transparent !important; box-shadow: none !important; border-radius: 0 !important;';
  const look = vscode.window.createTextEditorDecorationType({
    textDecoration: [
      'none;',
      zen('', plain),
      zen(' :is(.part.titlebar, .part.editor, .part.editor > .content)', plain),
      zen(' .part.titlebar > .titlebar-container', 'visibility: hidden !important;'),
      zen(' .part.titlebar .window-title', 'visibility: visible !important; color: var(--vscode-titleBar-inactiveForeground) !important;'),
      // A softer shadow when the text goes on under the title, as wide as the window
      zen(' .part.editor .scroll-decoration', 'box-shadow: none !important;'),
      zen(':has(.part.editor .scroll-decoration) .part.titlebar', 'overflow: visible !important; &::after { content: ""; position: absolute; top: 100%; left: 0; right: 0; height: 10px; z-index: 10; pointer-events: none; background: linear-gradient(rgb(0 0 0 / 15%), transparent); }'),
    ].join(' '),
  });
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
  };
  const listener = vscode.window.onDidChangeTextEditorOptions(({ textEditor }) => update(textEditor));
  globalThis.zen = {
    problems: () => hide(!style),
    dispose() {
      listener.dispose();
      look.dispose();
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
