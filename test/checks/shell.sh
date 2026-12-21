# zsh starts clean and with everything loaded, and logins end up in it
. ./lib.sh

loads_everything() {
  in_terminal "zsh -ic 'for name in _zsh_autosuggest_start fzf-tab-complete _zsh_highlight fzf-history-widget __zoxide_z prompt_starship_precmd; do
    (( \$+functions[\$name] )) || echo missing \$name; done'"
}
function_files_are_valid() {
  for file in "$HOME"/.config/zsh/functions/*; do zsh -n "$file" || return 1; done
}
ls_understands_old_flags() { # -t and -L mean something else in eza
  in_new_shell 'cd /usr && ls -ltr && ls -la && ls -Lh && ll' >/dev/null && echo | in_new_shell 'cd /usr && ls' | grep -q bin
}
finds_with_ag() {
  dir=$(mktemp -d) && cd "$dir" && git init -q && echo build/ >.gitignore && mkdir build && echo needle >build/hidden.txt && echo needle >seen.txt
  found=$(in_new_shell 'ag -l needle; echo /; ag -u -l needle | sort; echo /; ag -g seen' | tr '\n' ' ')
  rm -rf "$dir"
  [ "$found" = "seen.txt / build/hidden.txt seen.txt / seen.txt " ] || { echo "found: $found"; return 1; }
}
takes() { # a new folder, and a repo
  dir=$(cd "$(mktemp -d)" && pwd -P) && git init -q --bare "$dir/some repo.git"
  went=$(cd "$dir" && in_new_shell 'take "a/new one" && pwd; cd ../..; take "$PWD/some repo.git" 2>/dev/null; pwd')
  rm -rf "$dir"
  [ "$went" = "$dir/a/new one
$dir/some repo" ] || { echo "$went"; return 1; }
}
login_shell_is_zsh() {
  [ "$(uname -s)" = Linux ] || return 0 # the default on macOS
  sudo -n true 2>/dev/null || return 0 # without sudo, ~/.profile switches to zsh instead
  shell=$(getent passwd "$(id -un)" | cut -d: -f7)
  case $shell in */zsh) ;; *) echo "login shell is $shell"; return 1 ;; esac
}
login_switches_to_zsh() {
  out=$(printf 'echo "shell=$ZSH_NAME"; exit\n' | in_terminal bash -li)
  case $out in *shell=zsh*) ;; *) echo "$out"; return 1 ;; esac
}
bash_keeps_its_command() { bash -lic 'echo kept' 2>/dev/null | grep -q kept; }

check "zsh starts without output" quiet in_terminal zsh -i -c exit
check "zsh loads its plugins and tools" quiet loads_everything
check "zsh functions are valid" function_files_are_valid
check "ls takes the old flags" ls_understands_old_flags
check "ag finds like before" finds_with_ag
check "take makes a folder or clones a repo, and goes there" takes
check "the login shell is zsh" login_shell_is_zsh
if [ "$(uname -s)" = Linux ]; then
  check "an interactive login switches to zsh" login_switches_to_zsh
  check "bash -lic still runs its command" bash_keeps_its_command
fi
exit $failed
