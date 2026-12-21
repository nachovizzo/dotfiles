# git, tmux, the debugger and Ghostty accept their configs, and what matters in them works
. ./lib.sh
work=$(cd "$(mktemp -d)" && pwd -P)
repo=$work/repo
trap 'tmux kill-server 2>/dev/null; rm -rf "$work"' EXIT

prints() { # regex, command...: the regex must be in its output
  regex=$1; shift
  out=$("$@" 2>&1)
  echo "$out" | grep -qE -- "$regex" || { echo "$out"; return 1; }
}

# git
commits() { # which needs the name, the email and main from the config. The next checks use this repo
  git init -q "$repo" && cd "$repo" && echo one >file && git add file && git commit -qm first &&
    git switch -qc other && git commit -qm second --allow-empty && git switch -q main && echo two >file
}
adds_a_patch() { cd "$repo" && printf 'y\n' | git -c color.ui=always add -p && git diff --quiet; }
keeps_big_files_in_lfs() {
  cd "$repo" && git lfs track '*.bin' && echo big >a.bin && git add . && git commit -qm big && prints git-lfs git show HEAD:a.bin
}
check "git commits with its config" quiet commits
check "a diff goes through delta" prints 'modified: file' in_terminal TERM=xterm-256color git -C "$repo" diff
check "git add -p works with delta" adds_a_patch
check "git bb shows the other branches" prints 'other .*second' git -C "$repo" bb
check "git keeps big files in LFS" keeps_big_files_in_lfs

# tmux, in a server of its own
tmux() { command tmux -L verify-$$ "$@"; }
starts() { tmux new-session -d -x 120 -y 30 -c "$repo" && tmux source-file ~/.config/tmux/tmux.conf; }
press() { # keys...: as if they were typed, not faster, which tmux takes for a paste. Then a second for what they start
  { for key; do echo "send-keys -K '$key'"; sleep 0.1; done; sleep 1; } | tmux -C attach >/dev/null
}
active() { tmux display-message -p "#{pane_index}${1:-}"; }
splits_in_the_same_folder() { press C-b '|' && prints "^2 $repo$" active ' #{pane_current_path}'; }
moves_without_prefix() { # but not out of Neovim, which gets the key and decides
  press C-h; left=$(active); press C-l; right=$(active)
  tmux respawn-pane -k 'nvim -u NONE -i NONE'; sleep 1; press C-h
  [ "$left $right $(active)" = "1 2 2" ] || { echo "Ctrl+H, Ctrl+L, and Ctrl+H in Neovim end in $left $right $(active)"; return 1; }
}
copies() { # to a file here, not to the clipboard
  tmux set -s copy-command "cat >'$work/copied'"
  tmux new-window 'echo copy this; sleep 60'; sleep 1
  press C-b [ g v L y && prints '^copy this$' cat "$work/copied"
}
check "tmux accepts its config" quiet starts
check "prefix | splits in the same folder" splits_in_the_same_folder
check "Ctrl+H and Ctrl+L move between panes" moves_without_prefix
check "v and y copy in tmux" copies

# The debugger
if [ "$(uname -s)" = Linux ]; then
  printf '#include <vector>\nint main() {\n  std::vector<int> v{1, 2, 3};\n  return v[0];\n}\n' >"$work/v.cpp"
  g++ -g -o "$work/v" "$work/v.cpp"
  check "gdb accepts its config" quiet gdb -batch
  check "gdb shows what a std::vector has" prints 'length 3.*= 1.*= 2.*= 3' gdb -batch -ex 'break 4' -ex run -ex 'print v' "$work/v"
else
  check "lldb accepts its config" prints 'before .* = 6' lldb -b -o 'settings show stop-line-count-before'
fi

# Ghostty, where there is a screen
ghostty=$(command -v ghostty || ls /Applications/Ghostty.app/Contents/MacOS/ghostty /snap/bin/ghostty 2>/dev/null)
if [ -n "$ghostty" ]; then
  check "Ghostty accepts its config" quiet at_most 30 "$ghostty" +validate-config --config-file="$HOME/.config/ghostty/config.ghostty"
fi
exit $failed
