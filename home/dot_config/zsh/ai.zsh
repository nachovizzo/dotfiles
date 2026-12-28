# Cmd+I (Alt+I on Linux): say what you want in a box, and the command for it runs right away. One that changes something
# shows a dry run first: y runs it, Esc cancels it
ai-prompt() {
  local cmd
  cmd=$(ask_command "$BUFFER") && BUFFER=$cmd
  zle reset-prompt
  [[ -z $cmd ]] || zle accept-line
}
zle -N ai-prompt
bindkey '^[i' ai-prompt
