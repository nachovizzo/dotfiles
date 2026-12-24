-- The open files at the top, as in VS Code: the one on the screen has the color of the editor and a button to close it,
-- and the others are gray. A dot marks the ones with changes
local left, right, close = "\u{e0ba}", "\u{e0b8}", "\u{ea76}" -- the slanted sides, and VS Code's own icon

require("mini.tabline").setup({
  format = function(buf, label)
    local icon = MiniIcons.get("file", vim.api.nvim_buf_get_name(buf))
    local shown, dot = vim.fn.bufwinnr(buf) > 0, vim.bo[buf].modified and "●"
    return ("%s %s %s %s %s"):format(shown and left or " ", icon, label, dot or shown and close or " ", shown and right or " ")
  end,
})

function _G.close_tab(buf) Snacks.bufdelete(buf) end

-- mini.tabline has one color for each tab, so the ones of the icon and the sides, and the button, are added to its text
function _G.tabline()
  local switch = "%%(%d+)@MiniTablineSwitchBuffer@"
  return (MiniTabline.make_tabline_string()
    :gsub("(" .. switch .. "[^@]-)(" .. close .. ")", "%1%%%2@v:lua.close_tab@%3")
    :gsub("(%%#MiniTabline%w+#)(" .. switch .. "[^ ]* +)([^ %%]+)", function(color, start, buf, text)
      local icon, icon_color = MiniIcons.get("file", vim.api.nvim_buf_get_name(tonumber(buf)))
      return text == icon and color .. start .. "%$" .. icon_color .. "$" .. icon .. color or nil
    end)
    :gsub(left, "%%#TabSide#" .. left .. "%%#MiniTablineCurrent#")
    :gsub(right, "%%#TabSide#" .. right))
end
vim.o.tabline = "%!v:lua.tabline()"
