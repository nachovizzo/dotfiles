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
export DATASETS=$HOME/data/
# uv venv includes pip, for projects whose Makefile or docs call it
export UV_VENV_SEED=1
# One download of each C++ dependency for all projects
export CPM_SOURCE_CACHE=$HOME/.cache/CPM
