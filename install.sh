#!/bin/sh
# Installs the dotfiles on a new machine, without root:
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/nachovizzo/dotfiles/main/install.sh)" -- [options]
#
# Options:
#   --profile dev|minimal  dev: full workstation. minimal: shell tools, no root. Asked if not given
#   --branch NAME          install another branch of the repo, default main
#   --source DIR           install from a local folder instead of GitHub, a clone or a plain copy (tests)
set -eu

repo=nachovizzo/dotfiles
branch=main
source_dir=
while [ $# -gt 0 ]; do
  case $1 in
  --profile) DOTFILES_PROFILE=$2; export DOTFILES_PROFILE; shift ;;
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
exec chezmoi init --apply --branch "$branch" "$repo"
