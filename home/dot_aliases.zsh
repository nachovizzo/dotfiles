# Same commands as always, newer tools behind them. To run the old one: command cat, or \cat
# oh-my-zsh brings the git aliases, take, x, z and the folder ones (..., d, 1 to 9)

# Files
alias cat='bat --paging=never --style=plain'
alias l='ls -la'
alias la='ls -lA'
alias ll='ls -l --sort=modified --classify=always'
alias tree='eza --tree --icons=auto --group-directories-first'
alias de='cd ~/dev'
alias deko='cd ~/Desktop'
alias taker='take "$(mktemp -d)"'

# Programs
alias htop='btop'
alias lg='lazygit'
alias pipx='uv tool'
alias vi='nvim' vim='nvim'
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
