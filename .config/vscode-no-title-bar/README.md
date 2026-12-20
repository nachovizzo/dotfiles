# VS Code without a title bar (macOS)

Removed on 2026-12-19 because it made the UI slow. Nothing here is active. Worked with VS Code 1.151.1 and the
extension `subframe7536.custom-ui-style` 0.7.3, which patches the VS Code app.

- `settings.jsonc`: the settings, with the CSS that makes room for the traffic lights and the drag areas
- `traffic_lights.js`: hides the traffic lights in Zen mode, and follows the zoom
- `title_bar.lua`: switches the title bar on and off

## To use it again

1. `code --install-extension subframe7536.custom-ui-style`
2. Copy `traffic_lights.js` to `~/.config/nvim-vscode/` and `title_bar.lua` to `~/.config/nvim-vscode/lua/`
3. Merge `settings.jsonc` into settings.json, replacing `window.titleBarStyle` and
   `window.customTitleBarVisibility`
4. Optional, in init.vim: `nnoremap <silent><leader>a <Cmd>lua require('title_bar').toggle()<CR>`
5. Run "Custom UI Style: Reload", then quit VS Code with Cmd+Q and reopen it. Again after every VS Code update

To find out what is slow, try first without `external.imports`, then without the `:has()` and `:not()` rules.
That was never measured.

## To remove it

"Custom UI Style: Rollback", undo the steps above, then uninstall the extension and restart.
