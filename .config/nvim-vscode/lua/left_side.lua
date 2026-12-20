-- Hides the activity bar and the sidebar together, and brings back the sidebar only if it was open.
--
-- VS Code does not tell extensions whether the sidebar is open, so this closes it and checks if the
-- editors got wider.
local M = {}

local TOGGLE = [[
  const run = vscode.commands.executeCommand;
  const sum = (groups) => groups.reduce((total, group) => total + (group.size || 0), 0);
  // Stacked editors only report their heights. As a single column they look the same, and have a width
  const layout = await run('vscode.getEditorLayout');
  const stacked = layout.orientation === 1 && !layout.groups.some((group) => group.groups);
  if (stacked) {
    const column = layout.groups.length === 1 ? {} : { groups: layout.groups };
    await run('vscode.setEditorLayout', { orientation: 0, groups: [column] });
  }
  const width = async () => {
    const { orientation, groups } = await run('vscode.getEditorLayout');
    if (orientation === 0) return sum(groups);
    return sum(groups.find((group) => group.groups)?.groups ?? []);
  };
  const barHidden = () =>
    vscode.workspace.getConfiguration('workbench').get('activityBar.location') === 'hidden';

  const before = await width();
  await run('workbench.action.closeSidebar');
  const sidebarWasOpen = (await width()) > before + 1;
  if (stacked && layout.groups.length > 1) await run('vscode.setEditorLayout', layout);

  if (sidebarWasOpen || !barHidden()) {
    globalThis.leftSideReopen = sidebarWasOpen;
    if (!barHidden()) await run('workbench.action.toggleActivityBarVisibility');
  } else {
    await run('workbench.action.toggleActivityBarVisibility');
    if (globalThis.leftSideReopen) await run('workbench.action.focusSideBar');
  }
  await run('workbench.action.focusActiveEditorGroup');
]]

function M.toggle()
  require("vscode").eval_async(TOGGLE)
end

return M
