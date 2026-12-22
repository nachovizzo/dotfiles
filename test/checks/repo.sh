# The installed files are the repo's, installing again changes nothing, and the prompt notices a changed file
. ./lib.sh

prompt_shows_changed_dotfiles() { # a comment in ~/.rgignore, which no other check minds
  prompt="zsh -ic 'cd; _dotfiles_status; sleep 2; starship prompt'"
  out=$(in_terminal "$prompt")
  case $out in *dotfiles*) echo "before the change: $out"; return 1 ;; esac
  echo '# changed by a check' >>"$HOME/.rgignore"
  out=$(in_terminal "$prompt")
  chezmoi apply --no-tty --force "$HOME/.rgignore"
  case $out in *dotfiles*) ;; *) echo "$out"; return 1 ;; esac
}

check "files match the repo" chezmoi verify
check "installing again changes nothing" quiet chezmoi apply --no-tty
check "the prompt shows a changed dotfile" prompt_shows_changed_dotfiles
exit $failed
