#!/bin/sh
# Installs this clone, as it is on disk, on this Mac but in a throwaway home folder and with an empty environment,
# like a new user. Then runs verify.sh. The real home folder is not touched. Like docker.sh, it installs a plain copy of
# the files git would commit.
# Homebrew is shared by the whole Mac, so outside CI this stops if the install would add anything to it.
#   DOTFILES_BRANCH=name  install that branch from GitHub with the curl one-liner, instead of this clone
set -eu
cd "$(dirname "$0")/.."
work=$(cd "$(mktemp -d)" && pwd -P)
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
mkdir "$work/home" "$work/repo"
git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - 2>/dev/null | tar -xf - -C "$work/repo"

if [ -z "${CI:-}" ]; then
  chezmoi execute-template --source "$work/repo" <"$work/repo/home/dot_Brewfile.tmpl" >"$work/Brewfile"
  if ! HOMEBREW_NO_AUTO_UPDATE=1 /opt/homebrew/bin/brew bundle check --no-upgrade --verbose --file="$work/Brewfile"; then
    echo "macos.sh: the install would add these to this Mac's Homebrew. Install them first, or let CI test this" >&2
    exit 1
  fi
fi

clean() {
  env -i HOME="$work/home" USER="$(id -un)" LOGNAME="$(id -un)" SHELL=/bin/zsh TERM=xterm-256color \
    TMPDIR="${TMPDIR:-/tmp}" HOMEBREW_NO_AUTO_UPDATE=1 PATH=/usr/bin:/bin:/usr/sbin:/sbin "$@"
}
cd "$work/home"
if [ -n "${DOTFILES_BRANCH:-}" ]; then
  url=https://raw.githubusercontent.com/nachovizzo/dotfiles/$DOTFILES_BRANCH/install.sh
  clean sh -c "$(curl -fsSL "$url")" -- --branch "$DOTFILES_BRANCH"
else
  clean sh "$work/repo/install.sh" --source "$work/repo"
fi
clean sh "$work/repo/test/verify.sh"
