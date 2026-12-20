-- Switches VS Code's own title bar on and off without a restart, to compare it with the window that has only
-- the traffic lights. The choice is kept in settings.json.
--
-- With "window.titleBarStyle": "native" the bar only shows if there is something in it, hence the command
-- center. The room for the traffic lights goes away with it, see custom-ui-style.stylesheet in settings.json.
local M = {}

local TOGGLE = [[
  const config = vscode.workspace.getConfiguration('window');
  const show = config.get('customTitleBarVisibility') === 'never';
  const target = vscode.ConfigurationTarget.Global;
  await config.update('commandCenter', show, target);
  await config.update('customTitleBarVisibility', show ? 'auto' : 'never', target);
]]

function M.toggle()
  require("vscode").eval_async(TOGGLE)
end

return M
