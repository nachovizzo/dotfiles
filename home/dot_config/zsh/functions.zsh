# Functions that change the current shell. oh-my-zsh loads every *.zsh file in this folder

# ls is eza: replaces the alias oh-my-zsh makes
unalias ls 2>/dev/null
ls() {
  # ls [flags] [path...]: eza. Flags that mean something else there, such as -t in ls -ltr, get the real ls
  if [[ "${(M)@:#-[^-]*}" = *[tSLcuUsXv]* ]]; then
    command ls -hF --color=auto "$@"
  else
    (( ${@[(I)[^-]*]} )) || set -- "$@" . # without a path, eza lists what comes from a pipe
    eza --icons=auto --group-directories-first "$@"
  fi
}

ag() {
  # ag [flags] pattern [path...]: the silver searcher's command line, on ripgrep
  #   -g name  list the files whose name matches    -u  hidden and ignored files too    -Q  not a regex
  local -a flags
  local name
  while (( $# )); do
    case $1 in
      -g) name=$2; shift ;;
      -u) flags+=(-uu) ;;
      -Q) flags+=(--fixed-strings) ;;
      *) flags+=("$1") ;;
    esac
    shift
  done
  if [[ -n $name ]]; then
    rg --files "${flags[@]}" | rg --smart-case -- "$name"
  else
    rg --smart-case "${flags[@]}"
  fi
}

# Like yadm did, the prompt shows a dim ⌂ when the home differs from the dotfiles: chezmoi status and chezmoi diff say
# how. chezmoi takes 0.2 s, so it runs in the background after each command, and the next prompt shows what it found
_dotfiles_status() {
  [[ -n $_dotfiles_pid ]] && kill -0 $_dotfiles_pid 2>/dev/null && return # the last one is still running
  { chezmoi status >|~/.cache/dotfiles-status.$$ 2>/dev/null; mv -f ~/.cache/dotfiles-status.$$ ~/.cache/dotfiles-status } &!
  _dotfiles_pid=$!
}
precmd_functions+=(_dotfiles_status)
