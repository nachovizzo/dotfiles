# Cmd+I (Alt+I on Linux): say what you want in a box, and Claude Code's command for it runs right away. One that touches
# files first shows what it would do: y runs it, Esc leaves it on the line to edit

# Does this command, or a part of it, change something? Does not rely on the model's word. Asks too often, not too rarely
_ai_changes_things() {
  setopt local_options extended_glob
  local cmd=${1//(2>&1|(2|&|)>[[:space:]]#\/dev\/null)/}
  local words='rm|zmv|gzip|gunzip|zip|uninstall|rmdir|unlink|shred|trash|mv|cp|ln|dd|rename|install|rsync|rclone|truncate|tee|touch|mkdir|chmod|chown|patch|tar|unzip|ouch|sudo|kill|killall|pkill|eval|sh|bash|zsh|python3?|perl|ruby|node'
  [[ $cmd =~ "(^|[^[:alnum:]_.-])($words)([^[:alnum:]_.-]|\$)" ]] ||
    [[ $cmd =~ '(^|[^-=])>' || $cmd =~ '-(delete|fprint)' || $cmd =~ 'sed .*-[a-zA-Z]*i' ]] ||
    [[ $cmd =~ 'git .*(add|am|apply|checkout|cherry-pick|clean|commit|merge|pull|push|rebase|reset|restore|revert|stash|switch)' ]]
}

ai-prompt() {
  local -a box=(fzf --height=~50% --layout=reverse --border=rounded --no-info --no-separator)
  local -a lines words
  local ask out cmd dry
  ask=$($box --disabled --print-query --query="$BUFFER" --prompt='❯ ' --pointer=' ' \
    --border-label=' ✻ Ask for a command ' --color=border:magenta,label:magenta,prompt:magenta </dev/null)
  zle reset-prompt
  [[ -n ${ask// /} ]] || return 0

  zle -R "✻ Thinking: $ask"
  out=$(print -r -- "$ask" | claude -p --model haiku --effort low --safe-mode --tools "" --no-session-persistence \
    --system-prompt "Translate the request into one shell command for $(uname -s), zsh, in the folder $PWD. Reply with raw text only, no markdown, no explanation.
Line 1: the command, on one line.
Line 2, only if the command creates, moves, renames, copies, changes or deletes files: a second command that only reads, and prints each thing the first one would do, one per line, like 'old name -> new name' or 'delete: name'. Without redirections, and with (N) after every glob.
Both run in that folder already: no cd." 2>/dev/null)
  lines=(${(f)out}) cmd=$lines[1] dry=$lines[2] words=(${(z)cmd})
  if [[ -z $cmd ]]; then
    zle -M "claude failed. To see why: claude -p hi"
    return 1
  fi

  BUFFER=$cmd CURSOR=${#cmd}
  whence -- $words[1] >/dev/null || return 0 # not a command: an answer in words, or something to look at first
  if [[ -n $dry ]] || _ai_changes_things "$cmd"; then
    if [[ -z $dry ]] || _ai_changes_things "$dry"; then
      dry="(no safe dry run for this one: read the command)"
    else
      dry=$(eval "$dry" 2>&1 </dev/null) || dry="(the dry run failed: read the command)"$'\n'$dry
    fi
    zle -R
    print -r -- "${dry:-(the dry run found nothing to do)}" | $box --disabled --no-input \
      --border-label=' Dry run: y runs it, Esc edits it ' --color=border:yellow,label:yellow \
      --bind='enter:ignore,y:accept' >/dev/null
    local answer=$?
    zle reset-prompt
    (( answer == 0 )) || return 0
  fi
  zle accept-line
}
zle -N ai-prompt
bindkey '^[i' ai-prompt
