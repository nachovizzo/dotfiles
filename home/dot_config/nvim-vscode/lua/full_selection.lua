-- Visual selection up to the right edge of the editor, instead of up to the end of the text.
--
-- To go back to VS Code's own look, remove the line that loads this file in init.vim. The command
-- :FullSelection turns it off and on until the next reload, to compare both.
--
-- VS Code has no setting for it, but does not check the CSS of a text decoration, so this nests rules for the
-- selection in one. The :not(&) lets them apply outside of the decoration, and the #id makes them win over VS Code's
-- own. In a selection made with v, the last line must still end at the cursor, so lines to widen are told apart by:
--   * the rounded corner that VS Code gives to the last line. It is immediate, but VS Code sometimes rounds
--     other lines too
--   * an invisible decoration over all lines but the last, which comes a moment later
-- With V, all lines are widened.
local ON = [[
  globalThis.fullSelection?.dispose(); // from before Neovim was restarted
  const rule = (selector, css) => `${selector}:not(#none) { ${css} }`;
  const line = '.monaco-editor .view-overlays > div';
  const wide = 'right: 0 !important; width: auto !important;';
  const style = (...rules) => vscode.window.createTextEditorDecorationType({
    isWholeLine: true,
    outline: ['none;', ...rules].join(' '),
  });
  const mark = style(
    rule(`${line} > .selected-text:not(&, .bottom-left-radius)`, wide),
    rule(`${line}:has(> &) > .selected-text`, wide),
    // The ruler is behind the selection, and not on top. isolation keeps it above the background
    rule('.monaco-editor .lines-content:not(&)', 'isolation: isolate;'),
    rule('.monaco-editor .view-ruler:not(&)', 'z-index: -1;'),
    // No round corners: VS Code makes them for lines that end with the text
    rule(`${line} > .selected-text:not(&)`, 'border-radius: 0 !important;'),
    rule(`${line} > .cslr.monaco-editor-background:not(&)`, 'display: none;'),
    rule(`${line} > .selected-text:has(+ .cslr.monaco-editor-background):not(&)`, 'display: none;'),
  );
  const update = (editor) => editor.setDecorations(mark, editor.selections
    .filter(({ start, end }) => start.line < end.line)
    .map(({ start, end }) => new vscode.Range(start.line, 0, end.line - 1, 0)));
  const listener = vscode.window.onDidChangeTextEditorSelection((event) => update(event.textEditor));
  let linewise;
  globalThis.fullSelection = {
    linewise(on) {
      linewise?.dispose();
      linewise = on ? style(rule(`${line} > .selected-text:not(&)`, wide)) : undefined;
    },
    dispose() {
      listener.dispose();
      mark.dispose();
      linewise?.dispose();
      globalThis.fullSelection = undefined;
    },
  };
  vscode.window.visibleTextEditors.forEach(update);
]]

local enabled = false

local function run(code)
  require("vscode").eval_async(code)
end

local function set(on)
  enabled = on
  run(on and ON or "globalThis.fullSelection?.dispose();")
end

vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function() set(true) end })
vim.api.nvim_create_autocmd("ModeChanged", {
  pattern = { "*:V", "V:*" },
  callback = function()
    if enabled then
      run("globalThis.fullSelection?.linewise(" .. tostring(vim.v.event.new_mode == "V") .. ");")
    end
  end,
})
vim.api.nvim_create_user_command("FullSelection", function() set(not enabled) end, {})
