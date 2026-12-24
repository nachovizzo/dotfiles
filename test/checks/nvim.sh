# Neovim starts clean, its language servers work without any setup, and the config for VS Code loads
. ./lib.sh
work=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$work"' EXIT

in_nvim() { # file, Lua code: opens the file and runs the code, which fails with an error. wait(what, condition) helps
  { cat <<'LUA'
local function wait(what, condition) assert(vim.wait(20000, condition, 50), "no " .. what) end
local function has(method) return next(vim.lsp.get_clients({ bufnr = 0, method = "textDocument/" .. method })) end
local function type_keys(keys) vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false) end
LUA
    printf '%s\n' "$2"; } >"$work/check.lua"
  at_most 60 nvim --headless "$1" +"lua local ok, err = xpcall(dofile, debug.traceback, '$work/check.lua')
    if not ok then io.stderr:write(err) vim.cmd.cquit() end" +qa!
}

plugins_are_locked() {
  in_nvim "$work/x" 'for name, plugin in pairs(vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/nvim-pack-lock.json"))).plugins) do
    local head = vim.system({ "git", "-C", vim.fn.stdpath("data") .. "/site/pack/core/opt/" .. name, "rev-parse", "HEAD" }):wait().stdout
    assert(vim.trim(head) == plugin.rev, name .. " is at " .. head)
  end
  assert(vim.g.colors_name == "xcodehc")'
}
has_its_keys() {
  in_nvim "$work/x" 'for _, key in ipairs({ "<C-p>", "<Space>f", "<Space>m", "<Space>b", "<Space>R", "gd", "gr", "gh", "gc", "Q", "H", "L", "Z", "<C-h>" }) do
    assert(vim.fn.maparg(key, "n") ~= "", key .. " does nothing")
  end'
}
explores() { # in the editor's colors, and P shows the file without its license, wider than the tree
  mkdir "$work/explorer" && cd "$work/explorer" || return
  printf '// Copyright\n//\n//\n//\n//\n// MIT License\nint x;\n' >a.cpp
  in_nvim a.cpp 'local function background(group) return vim.api.nvim_get_hl(0, { name = group, link = false }).bg end
    vim.g.EXPLORER_PREVIEW, vim.g.EXPLORER_WIDTH = nil, nil -- what it remembers
    type_keys("<Space><Space>")
    local explorer
    wait("file in the explorer", function()
      explorer = Snacks.picker.get({ source = "explorer" })[1]
      local item = explorer and explorer:current()
      return item and item.file:find("a.cpp")
    end)
    assert(background("SnacksPickerList") == background("Normal"), "it has another background")
    assert(not explorer.preview.win:valid(), "it opens with the preview")
    for _, key in ipairs({ "<Left>", "<Down>", "<Up>", "<Right>" }) do
      local map = vim.api.nvim_buf_call(explorer.list.win.buf, function() return vim.fn.maparg(key, "n", false, true) end)
      assert(map.buffer == 1, key .. " does nothing")
    end
    explorer:action("toggle_preview")
    wait("preview after the license", function()
      return explorer.preview.win:valid() and vim.fn.line("w0", explorer.preview.win.win) == 7
    end)
    local tree, preview = explorer.list.win.win, explorer.preview.win.win
    local width = vim.api.nvim_win_get_width
    assert(width(tree) < width(preview), "the tree is as wide as the preview")
    local function reopen(keys)
      explorer:close()
      vim.wait(200)
      type_keys(keys)
      wait("explorer with " .. keys, function()
        explorer = Snacks.picker.get({ source = "explorer" })[1]
        local item = explorer and explorer:current()
        return item and item.file:find("a.cpp")
      end)
    end
    explorer:action("remember_preview")
    explorer:action("remember_preview")
    reopen("<Space><Space>")
    wait("preview like the last time", function() return explorer.preview.win:valid() end)
    reopen("<Space>m")
    assert(not explorer.preview.win:valid(), "the sidebar opens with the preview")
    explorer:action("remember_preview")
    wait("preview of the sidebar", function() return explorer.preview.win:valid() end)
    explorer:action({ "leave_preview", "confirm" })
    vim.wait(500)
    assert(not explorer.closed and not explorer.preview.win:valid(), "opening a file closes the sidebar, or leaves its preview")
    explorer:close()
    type_keys("Z")
    reopen("<Space><Space>")
    explorer:action("confirm")
    wait("closed explorer after opening a file in zen mode", function() return explorer.closed end)
    reopen("<Space>m")
    assert(vim.o.showtabline == 0, "the sidebar ends zen mode")'
}
knows_cpp() { # the system's headers too, in a new CMake project
  mkdir "$work/cpp" && cd "$work/cpp" || return
  printf 'cmake_minimum_required(VERSION 3.16)\nproject(p CXX)\nadd_executable(p main.cpp)\n' >CMakeLists.txt
  printf '#include <vector>\nint twice(int x) { return 2 * x; }\nint main() { std::vector<int> v; return   twice(v.size()); }\n' >main.cpp
  cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON >/dev/null && ln -s build/compile_commands.json . || return
  in_nvim main.cpp 'wait("clangd", function() return has("definition") end)
    local answered
    vim.api.nvim_create_autocmd("DiagnosticChanged", { callback = function() answered = true end })
    wait("diagnostics", function() return answered end)
    local problems = vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
    assert(#problems == 0, vim.inspect(problems))
    vim.fn.cursor(3, 44)
    type_keys("gd")
    wait("jump to the definition", function() return vim.fn.line(".") == 2 end)
    type_keys("<Space>f")
    wait("formatting", function() return not table.concat(vim.fn.getline(1, "$"), "\n"):find("return   ") end)'
}
knows_python() {
  printf 'import sys\nimport os\nx = undefined_name\nprint( os, sys )\n' >"$work/a.py"
  in_nvim "$work/a.py" 'wait("ruff", function() return has("formatting") end)
    wait("problem with undefined_name", function() return #vim.diagnostic.get(0) > 0 end)
    type_keys("<Space>f")
    wait("formatting", function() return vim.fn.getline("$") == "print(os, sys)" end)
    assert(vim.fn.getline(1) == "import os", "the imports are not sorted")'
}
completes() { # types in a second Neovim, because in the first one the keys would wait for the end of this code
  printf 'def some_function():\n    pass\n\n\n' >"$work/b.py"
  in_nvim "$work/x" 'local other = vim.fn.jobstart({ "nvim", "--embed", "--headless", "'"$work"'/b.py" }, { rpc = true })
    local function eval(code) return vim.rpcrequest(other, "nvim_eval", code) end
    wait("ty", function() return eval([[luaeval("#vim.lsp.get_clients({ name = _A })", "ty")]]) > 0 end)
    vim.rpcrequest(other, "nvim_input", "Gisome_f")
    wait("completion", function() return eval("pumvisible()") == 1 end)
    vim.rpcrequest(other, "nvim_input", "<CR>")
    wait("accepted completion", function() return eval("getline(4)"):find("some_function") end)'
}
works_in_vscode() { # with a stand-in for the VS Code extension
  mkdir -p "$work/stub/lua" && cat >"$work/stub/lua/vscode.lua" <<'LUA'
local function record(name) _G.called = name end
return setmetatable({ call = record, action = record }, { __index = function() return function() end end })
LUA
  NVIM_APPNAME=nvim-vscode at_most 20 nvim --headless --cmd "let g:vscode = 1 | set rtp^=$work/stub | lua vim.g.vscode_channel, vim.rpcnotify = 1, function() end" "$work/x" \
    +'lua vim.api.nvim_feedkeys(vim.keycode("<Space>w"), "mx", false)
      if called ~= "workbench.action.files.save" or vim.fn.maparg("ys", "n") == "" or not require("zen").problems then vim.cmd.cquit() end' +qa!
}

check "nvim starts without output" quiet nvim --headless +qa
check "its plugins are at the locked revisions" quiet plugins_are_locked
check "its keys are there" quiet has_its_keys
check "the explorer: colors, preview without the license" quiet explores
check "C++: no errors, go to definition, formatting" quiet knows_cpp
check "Python: problems, formatting, sorted imports" knows_python
check "it completes while typing" quiet completes
check "the VS Code config works" quiet works_in_vscode
exit $failed
