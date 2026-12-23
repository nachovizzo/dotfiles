-- The open files at the top, as in VS Code: the current one in bold, icons with their colors, and a button to close
-- each one, which is a dot when there are changes
require("mini.tabline").setup({
  format = function(buf, label)
    local icon = MiniIcons.get("file", vim.api.nvim_buf_get_name(buf))
    return (" %s %s %s "):format(icon, label, vim.bo[buf].modified and "\u{ea71}" or "\u{ea76}") -- VS Code's own icons
  end,
})

function _G.close_tab(buf) Snacks.bufdelete(buf) end

-- mini.tabline has one color for each tab, so the icon's and the button are added to what it makes
function _G.tabline()
  local tab = "(%%#MiniTabline%w+#)(%%(%d+)@MiniTablineSwitchBuffer@%s*)([^%s%%]+)( [^%%]*)"
  return (MiniTabline.make_tabline_string():gsub(tab, function(color, switch, buf, icon, label)
    local _, icon_color = MiniIcons.get("file", vim.api.nvim_buf_get_name(tonumber(buf)))
    local plain = color:find("Current") and "%#Normal#" or color -- only the name is bold
    label = label:gsub("(%S+ )$", function(button) return plain .. "%" .. buf .. "@v:lua.close_tab@" .. button end)
    return plain .. switch .. "%$" .. icon_color .. "$" .. icon .. color .. label
  end))
end
vim.o.tabline = "%!v:lua.tabline()"
