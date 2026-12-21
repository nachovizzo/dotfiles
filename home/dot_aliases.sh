alias cb="cmake --build build -j"
alias cm="cmake -Bbuild -DCMAKE_EXPORT_COMPILE_COMMANDS=ON"
alias de='cd ~/dev'
alias deko='cd ~/Desktop'
alias ll='ls -hltrBF --color=auto'
alias meld='light_meld'
alias mkae='make'
# uv's Python: the project's inside a project or venv, the newest one elsewhere. Interactive shells only, so
# scripts, apt and ROS 2 keep the system's python3
alias python='uv run python'
alias py='uv run --with ipython ipython'
alias tkb='take build'
alias tmux='tmux -2'
alias ts='tmux new-session -s $(basename $(pwd))'
alias vim='nvim'
alias vi='nvim'
alias ydam='yadm'
alias taker='take $(mktemp -d)'

if [ "$SYSTEM_TYPE" = "Darwin" ]; then
  alias df='df -h'
  alias xcopy='pbcopy'
  alias open='open'
else
  alias df='df -h -xsquashfs -xtmpfs -xdevtmpfs'
  alias xcopy='xclip -selection clipboard'
  alias open='xdg-open'
fi
