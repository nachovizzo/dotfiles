#!/bin/sh
# Python command-line tools, each in its own environment with a Python from uv. Only their commands are put in
# ~/.local/bin. Runs again when this file changes. To add one by hand: uv tool install NAME
set -eu
export PATH="$HOME/.pixi/bin:$HOME/.local/bin:$PATH"
# black, isort and docformatter: Neoformat's Python formatters, see nvim/ftplugin/python.vim
for tool in ruff ipython black isort docformatter; do
  uv tool install --quiet "$tool"
done
