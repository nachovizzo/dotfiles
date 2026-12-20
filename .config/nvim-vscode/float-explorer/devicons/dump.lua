-- Print the dark and light icons of nvim-web-devicons as JSON
local out = {}
for kind, module in pairs({ dark = "icons-default", light = "icons-light" }) do
  local icons = require("nvim-web-devicons." .. module)
  out[kind] = { names = icons.icons_by_filename, extensions = icons.icons_by_file_extension }
end
io.stdout:write(vim.json.encode(out))
