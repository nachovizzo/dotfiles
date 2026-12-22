# The environment of every shell: ~/.zshenv reads it in zsh, ~/.profile in the others. Plain sh, fast and silent

if [ -d /opt/homebrew ]; then
  # What brew shellenv sets, without starting brew in every shell
  export HOMEBREW_PREFIX=/opt/homebrew HOMEBREW_CELLAR=/opt/homebrew/Cellar HOMEBREW_REPOSITORY=/opt/homebrew
  PATH=/opt/homebrew/bin:/opt/homebrew/sbin:$PATH
  export LC_ALL=en_US.UTF-8
else
  PATH=$HOME/.pixi/bin:$PATH
  export LC_ALL=C.UTF-8
fi
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

export EDITOR=nvim
export LESS="-R --mouse"
# Without one, bat and delta ask the terminal for its colors every time
export BAT_THEME='Monokai Extended'
# The prompt shows the machine's name in containers, as over SSH
[ -f /.dockerenv ] && export DOCKER_ENV=1
export DATASETS=$HOME/data/
# uv venv includes pip, for projects whose Makefile or docs call it
export UV_VENV_SEED=1
# One download of each C++ dependency for all projects
export CPM_SOURCE_CACHE=$HOME/.cache/CPM
