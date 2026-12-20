#!/bin/sh
# Checks an installed machine: the tools start, the configs load without errors, and a second apply changes
# nothing. Usage: test/verify.sh dev|minimal
set -u
profile=$1
export PATH="$HOME/.pixi/bin:$HOME/.local/bin:$PATH"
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

for tool in chezmoi zsh tmux nvim git fzf rg; do
  check "$tool is installed" command -v "$tool"
done
check "nvim starts without errors" quiet nvim --headless +'if v:errmsg != "" | echo v:errmsg | cquit | endif' +qa
check "nvim has its plugins and colors" quiet nvim --headless \
  +'if g:colors_name != "xcodedark" || !exists(":Telescope") || !exists(":Git") | cquit | endif' +qa
# script gives zsh a terminal, which its line editor needs
in_terminal() { script -qec "$*" /dev/null; }
zsh_loaded() {
  in_terminal "zsh -ic '[[ \$ZSH_THEME = fwalch* ]] && (( \$+functions[_zsh_autosuggest_start] )) && (( \$+functions[fzf-tab-complete] )) && echo loaded'" |
    grep -q loaded
}
login_is_zsh() { printf 'echo "shell=$ZSH_NAME"; exit\n' | in_terminal bash -li | grep -q shell=zsh; }
lic_keeps_command() { bash -lic 'echo kept' 2>/dev/null | grep -q kept; }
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
check "telescope-fzf-native is built" sh -c 'ls "$HOME"/.config/nvim/plugged/telescope-fzf-native.nvim/build/libfzf.*'
check "pixi puts no python or node in PATH" not_from_pixi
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
