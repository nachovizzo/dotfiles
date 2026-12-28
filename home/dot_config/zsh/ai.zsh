# Cmd+I (Alt+I on Linux): say what you want in a box, and the command for it runs right away. One that changes something
# shows a dry run first: y runs it, Esc cancels it
# Its history of requests is as long as the shell's
ai-prompt() {
  local cmd
  cmd=$(SAVEHIST=$SAVEHIST ask_command "$BUFFER") && BUFFER=$cmd
  zle reset-prompt
  [[ -z $cmd ]] || zle accept-line
}
zle -N ai-prompt
bindkey '^[i' ai-prompt
