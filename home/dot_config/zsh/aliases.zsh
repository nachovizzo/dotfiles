# Same commands as always, newer tools behind them. To run the old one: command cat, or \cat

# Files
alias cat='bat --paging=never --style=plain'
alias l='ls -la'
alias la='ls -lA'
alias ll='ls -l --sort=modified --classify=always'
alias tree='eza --tree --icons=auto --group-directories-first'
alias x='ouch decompress'
alias md='mkdir -p'
alias rd='rmdir'
alias de='cd ~/dev'
alias deko='cd ~/Desktop'
alias taker='take "$(mktemp -d)"'
alias history='fc -l 1' # all of it, not the last 16
alias -- -='cd -'
alias ...='../..' ....='../../..' .....='../../../..'
alias d='dirs -v | head -10'
for i in {1..9}; do alias $i="cd -$i"; done
unset i

# Programs
alias htop='btop'
alias pipx='uv tool'
alias vi='nvim' vim='nvim'
alias ta='tmux attach -t' tl='tmux list-sessions'
alias ts='tmux new-session -s "${PWD:t:gs/./_}"' # tmux does not allow dots in names
if [[ $OSTYPE = darwin* ]]; then
  alias df='df -h'
else
  alias df='df -h -xsquashfs -xtmpfs -xdevtmpfs'
  alias open='xdg-open'
fi

# C++ and Python. python is uv's: the project's inside a project or venv, the newest elsewhere. Only in interactive
# shells, so scripts, apt and ROS 2 keep the system's python3
alias cm='cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON'
alias cb='cmake --build build -j'
alias python='uv run python'
alias py='uv run --with ipython ipython'

# Videos: the video command's jobs by their old names
alias wsp_compress='video whatsapp' mkv_to_wsp='video whatsapp' mkv_to_mp4='video to-mp4'
alias compress_video='video compress' compress_video_gpu='video compress --gpu' speedup_video='video speedup'
alias cut_video='video cut' split_video='video split'

# Git, with oh-my-zsh's names
alias g='git'
alias lg='lazygit'
alias ga='git add' gaa='git add --all' gapa='git add --patch'
alias gb='git branch' gba='git branch --all' gbd='git branch --delete' gbD='git branch --delete --force'
alias gc='git commit --verbose' gca='git commit --verbose --all' gcmsg='git commit --message'
alias 'gc!'='git commit --verbose --amend' 'gcn!'='git commit --verbose --no-edit --amend'
alias gcl='git clone --recurse-submodules'
alias gco='git checkout' gcb='git checkout -b' gsw='git switch' gswc='git switch --create'
alias gcp='git cherry-pick' gcpa='git cherry-pick --abort' gcpc='git cherry-pick --continue'
alias gd='git diff' gds='git diff --staged' gdt='git diff-tree --no-commit-id --name-only -r'
alias gf='git fetch' gfa='git fetch --all --tags --prune'
alias gl='git pull' gp='git push' gpf='git push --force-with-lease --force-if-includes'
alias glog='git log --oneline --decorate --graph' gloga='git log --oneline --decorate --graph --all'
alias gm='git merge' gma='git merge --abort'
alias gr='git remote' grv='git remote --verbose'
alias grb='git rebase' grba='git rebase --abort' grbc='git rebase --continue' grbi='git rebase --interactive'
alias grh='git reset' grhh='git reset --hard' grs='git restore' grst='git restore --staged'
alias grt='cd "$(git rev-parse --show-toplevel || echo .)"'
alias gsh='git show'
alias gss='git status --short' gst='git status'
alias gsta='git stash push' gstl='git stash list' gstp='git stash pop' gsts='git stash show --patch'
alias gwt='git worktree' gwta='git worktree add' gwtls='git worktree list' gwtrm='git worktree remove'
