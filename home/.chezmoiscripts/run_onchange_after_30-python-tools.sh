#!/bin/sh
# Python command-line tools, each in its own environment with a Python from uv. Only their commands are put in
# ~/.local/bin. Runs again when this file changes. To add one by hand: uv tool install NAME
set -eu
export PATH="/opt/homebrew/bin:$HOME/.pixi/bin:$HOME/.local/bin:$PATH"
# black, isort and docformatter: Neoformat's Python formatters, see nvim/ftplugin/python.vim
# cmake and ninja, on Linux only (Homebrew has them on macOS): Kitware's self-contained builds, newer than apt's. They find only the system's libraries, unlike
# pixi's cmake. apt's cmake stays in /usr/bin for projects too old for the newest one
tools="ruff black isort docformatter"
[ "$(uname -s)" = Darwin ] || tools="$tools cmake ninja"
for tool in $tools; do
  uv tool install --quiet "$tool"
done
