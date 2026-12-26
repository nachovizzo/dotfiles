-- Copilot and Claude in the side bar. They wait for the question

-- Adds the selection to the current session, next to the ones that are already there
local COPILOT = [[
  if (vscode.window.activeTextEditor?.selection.isEmpty === false) {
    await vscode.commands.executeCommand('workbench.action.chat.attachSelection');
  }
  await vscode.commands.executeCommand('workbench.panel.chat.view.copilot.focus');
]]
-- New sessions, about the selection or else the file
local NEW_COPILOT = [[
  const { document, selection } = vscode.window.activeTextEditor ?? {};
  const range = selection && !selection.isEmpty ? new vscode.Range(selection.start, selection.end) : undefined;
  await vscode.commands.executeCommand('workbench.action.chat.open');
  await vscode.commands.executeCommand('workbench.action.chat.newChat');
  await vscode.commands.executeCommand('workbench.action.chat.open', { attachFiles: document ? [{ uri: document.uri, range }] : [] });
]]
local NEW_CLAUDE = [[
  const { document, selection } = vscode.window.activeTextEditor ?? {};
  const lines = selection && !selection.isEmpty ? `#${selection.start.line + 1}-${selection.end.line + 1}` : '';
  const prompt = document ? `@${vscode.workspace.asRelativePath(document.uri)}${lines} ` : '';
  await vscode.commands.executeCommand('claude-vscode.sidebar.open', { prompt });
]]

return {
  copilot = function() require("vscode").eval_async(COPILOT) end,
  new_copilot = function() require("vscode").eval_async(NEW_COPILOT) end,
  new_claude = function() require("vscode").eval_async(NEW_CLAUDE) end,
}
