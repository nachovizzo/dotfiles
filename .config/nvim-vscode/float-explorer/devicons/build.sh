#!/bin/sh
# Generate the VS Code icon theme from nvim-web-devicons. Run it again after updating that plugin.
# Needs nvim, fonttools (pip install fonttools), and network access for the Nerd Fonts symbols.
set -e
cd "$(dirname "$0")"
plugin=${DEVICONS:-$HOME/.config/nvim/plugged/nvim-web-devicons}
release=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/NerdFontsSymbolsOnly.tar.xz
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$release" -o "$tmp/font.tar.xz"
tar -xJf "$tmp/font.tar.xz" -C "$tmp" SymbolsNerdFont-Regular.ttf
nvim --clean --headless --cmd "set rtp^=$plugin" -l dump.lua > "$tmp/icons.json"
python3 build.py "$tmp/icons.json" "$tmp/SymbolsNerdFont-Regular.ttf"
