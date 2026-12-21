#!/bin/sh
# Checks an installed machine: the tools start, the configs load without errors, and a second apply changes
# nothing. Usage: test/verify.sh
set -u
if [ "$(uname -s)" = Darwin ]; then
  tools=/opt/homebrew/bin nvim=/opt/homebrew/bin/nvim cmake=/opt/homebrew/bin # where they must come from
else
  tools=$HOME/.pixi/bin nvim=$HOME/.local/bin/nvim cmake=$HOME/.local/bin
fi
export PATH="$tools:$HOME/.local/bin:$PATH"
failed=0
check() { # name, command...
  name=$1; shift
  if out=$("$@" 2>&1); then
    echo "ok    $name"
  else
    echo "FAIL  $name"; echo "$out" | sed 's/^/      /'; failed=1
  fi
}
quiet() { # the command must succeed without printing anything
  out=$("$@" 2>&1) || { echo "$out"; return 1; }
  [ -z "$out" ] || { echo "$out"; return 1; }
}

for tool in chezmoi zsh tmux nvim git fzf rg htop tree uv ruff black isort docformatter gcc g++ make cmake ninja; do
  check "$tool is installed" command -v "$tool"
done
check "nvim starts without errors" quiet nvim --headless +'if v:errmsg != "" | echo v:errmsg | cquit | endif' +qa
check "nvim has its plugins and colors" quiet nvim --headless \
  +'if g:colors_name != "xcodedark" || !exists(":Telescope") || !exists(":Git") | cquit | endif' +qa
# script gives zsh a terminal, which its line editor needs
in_terminal() {
  if [ "$(uname -s)" = Darwin ]; then
    # Another script command there. It also prints ^D and backspaces when its input ends
    script -q /dev/null sh -c "$*" </dev/null | tr -d '\b\r' | sed 's/^^D//'
  else
    script -qec "$*" /dev/null
  fi
}
zsh_loaded() {
  in_terminal "zsh -ic '[[ \$ZSH_THEME = fwalch* ]] && (( \$+functions[_zsh_autosuggest_start] )) && (( \$+functions[fzf-tab-complete] )) && echo loaded'" |
    grep -q loaded
}
login_is_zsh() { printf 'echo "shell=$ZSH_NAME"; exit\n' | in_terminal bash -li | grep -q shell=zsh; }
lic_keeps_command() { bash -lic 'echo kept' 2>/dev/null | grep -q kept; }
compiles_cpp() {
  dir=$(mktemp -d)
  printf '#include <iostream>\nint main() { std::cout << "built"; }\n' >"$dir/main.cpp"
  printf 'cmake_minimum_required(VERSION 3.16)\nproject(hello CXX)\nadd_executable(hello main.cpp)\n' >"$dir/CMakeLists.txt"
  cmake -S "$dir" -B "$dir/build" >/dev/null && cmake --build "$dir/build" >/dev/null && [ "$("$dir/build/hello")" = built ]
}
login_shell_is_zsh() {
  [ "$(uname -s)" = Linux ] || return 0 # the default on macOS
  sudo -n true 2>/dev/null || return 0 # without sudo, ~/.profile switches to zsh instead
  shell=$(getent passwd "$(id -un)" | cut -d: -f7)
  case $shell in */zsh) ;; *) echo "login shell is $shell"; return 1 ;; esac
}
# What a shell really finds, with the PATH from the dotfiles and not the one set above. Login shells too: macOS
# reorders PATH in them
shells_find_our_tools() {
  wrong=$(for flags in -c -lc -lic; do
    env PATH=/usr/bin:/bin:/usr/sbin:/sbin tools="$tools" nvim="$nvim" cmake="$cmake" zsh $flags '
      for tool in git tmux rg htop tree fzf uv; do [[ $(whence -p $tool) = $tools/$tool ]] || echo "wrong: $tool is $(whence -p $tool)"; done
      [[ $(whence -p nvim) = $nvim ]] || echo "wrong: nvim is $(whence -p nvim)"
      for tool in cmake ninja; do [[ $(whence -p $tool) = $cmake/$tool ]] || echo "wrong: $tool is $(whence -p $tool)"; done
      for tool in ruff; do [[ $(whence -p $tool) = $HOME/.local/bin/$tool ]] || echo "wrong: $tool is $(whence -p $tool)"; done
      [[ $(whence -p python3) != $HOME/* ]] || echo "wrong: python3 is $(whence -p python3)"' 2>/dev/null | sed -n "s/^wrong:/zsh $flags:/p"
  done)
  [ -z "$wrong" ] || { echo "$wrong"; return 1; }
}
cmake_finds_only_system_libraries() { # nothing from the home folder, where pixi and uv keep their libraries
  dir=$(mktemp -d)
  printf 'cmake_minimum_required(VERSION 3.16)\nproject(probe C)\nfind_package(ZLIB)\nfind_package(CURL)\nfind_package(OpenSSL)\n' \
    >"$dir/CMakeLists.txt"
  found=$(cmake -S "$dir" -B "$dir/build" 2>&1 | grep -E 'Found (ZLIB|CURL|OpenSSL)')
  case $found in *"$HOME"*) echo "$found"; return 1 ;; esac
}
check "shells find our tools first, and the system's python3" shells_find_our_tools
check "a C++ project builds with cmake" compiles_cpp
check "cmake finds only the system's libraries" cmake_finds_only_system_libraries
check "the login shell is zsh" login_shell_is_zsh
# coc: its extensions, its node out of PATH, and its service running
coc_extensions_installed() {
  for ext in $(nvim --headless +'echo join(g:coc_global_extensions)' +qa 2>&1); do
    [ -f "$HOME/.config/coc/extensions/node_modules/$ext/package.json" ] || { echo "missing $ext"; return 1; }
  done
}
coc_runs() {
  nvim --headless +'call wait(20000, "coc#rpc#ready()")' +'if !coc#rpc#ready() | cquit | endif' +qa
}
not_from_pixi() { # commands that pixi must not put in PATH, outside of Neovim and inside it
  for cmd in python python3 node npm; do
    case $(command -v "$cmd") in *"/.pixi/"*) echo "$cmd in PATH: $(command -v "$cmd")"; return 1 ;; esac
    inside=$(nvim --headless +"echo exepath('$cmd')" +qa 2>&1)
    case $inside in *"/.pixi/"*) echo "$cmd in Neovim's PATH: $inside"; return 1 ;; esac
  done
}
check "coc extensions are installed" coc_extensions_installed
check "coc starts" coc_runs
check "pixi puts no python or node in PATH" not_from_pixi
# Python: the system's python3 stays first in PATH, and everything of ours uses a Python from uv
python3_is_system() {
  [ "$(uname -s)" = Linux ] && [ -x /usr/bin/python3 ] || return 0
  [ "$(command -v python3)" = /usr/bin/python3 ] || { echo "python3 is $(command -v python3)"; return 1; }
}
tools_use_uv_python() {
  for tool in "$HOME"/.local/share/uv/tools/*/; do
    python=$(readlink -f "$tool/bin/python")
    case $python in "$HOME/.local/share/uv/python/"*) ;; *) echo "$tool uses $python"; return 1 ;; esac
  done
}
scripts_resolve() { # their dependencies exist for this machine, without installing them
  for script in ply_to_pcd visualize_ply; do uv tree --quiet --script "$HOME/.local/bin/$script" >/dev/null || return 1; done
}
check "python3 is the system's" python3_is_system
python_alias_is_newest() { # in an interactive zsh, outside any project
  version=$(cd /tmp && zsh -ic 'python -c "import sys; print(sys.version_info >= (3, 15))"' 2>/dev/null | tail -1)
  [ "$version" = True ] || { echo "python in zsh: $version"; return 1; }
}
check "python in zsh is uv's newest" python_alias_is_newest
check "Python tools use a Python from uv" tools_use_uv_python
check "ruff runs" ruff --version
check "Python scripts resolve" scripts_resolve
check "zsh starts without output" quiet in_terminal zsh -i -c exit
check "zsh has its theme and plugins" zsh_loaded
if [ "$(uname -s)" = Linux ]; then
  check "an interactive login switches to zsh" login_is_zsh
  check "bash -lic still runs its command" lic_keeps_command
fi
check "tmux config loads" quiet tmux -L verify -f "$HOME/.config/tmux/tmux.conf" new-session -d \; kill-server
check "files match the repo" chezmoi verify
check "a second apply changes nothing" quiet chezmoi apply --no-tty
exit $failed
