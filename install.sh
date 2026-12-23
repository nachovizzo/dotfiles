#!/bin/sh
# Installs the dotfiles on a new machine. Needs curl (the README installs it where it is missing), and sudo only
# to install missing system packages:
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)" -- [options]
#
# Options:
#   --branch NAME          install another branch of the repo, default main
#   --source DIR           install from a local folder instead of GitHub, a clone or a plain copy (tests)
set -eu

repo=nachovizzo/dotfiles
branch=main
source_dir=
while [ $# -gt 0 ]; do
  case $1 in
  --branch) branch=$2; shift ;;
  --source) source_dir=$2; shift ;;
  *) echo "install.sh: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done

bin=$HOME/.local/bin
export PATH="$bin:$PATH"
if ! command -v chezmoi >/dev/null 2>&1; then
  sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$bin"
fi

if [ -n "$source_dir" ]; then
  # Not chezmoi init: it would run git init in a folder that is not a clone, which may be read-only
  exec chezmoi apply --init --source "$source_dir"
fi
# A machine that has the dotfiles keeps its folder, which is in chezmoi's config
[ -e "$HOME/.config/chezmoi/chezmoi.toml" ] || set -- --source "$HOME/.local/share/dotfiles"
# The built-in git: a new Mac has a git that only opens a dialog to install the Command Line Tools
chezmoi init --use-builtin-git=true --branch "$branch" "$@" "$repo"

# The key that opens the encrypted files. It is in the repo, behind a password
key=$HOME/.config/chezmoi/key.txt
if [ ! -e "$key" ] && [ -t 0 ]; then
  printf 'Install the SSH key and the other secrets too? It asks for their password [y/N] '
  read -r answer
  case $answer in
  [yY]*) (umask 077 && chezmoi age decrypt --passphrase --output "$key" "$(chezmoi source-path)/.key.txt.age") ;;
  esac
fi
exec chezmoi apply
