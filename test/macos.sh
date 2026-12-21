#!/bin/sh
# Installs this clone, as it is on disk, on this Mac but in a throwaway home folder and with an empty environment,
# like a new user. Then runs verify.sh. The real home folder is not touched. Like docker.sh, it installs a plain copy
# of the files git would commit. The Command Line Tools, if missing, are installed for real.
#   DOTFILES_BRANCH=name  install that branch from GitHub with the curl one-liner, instead of this clone
set -eu
cd "$(dirname "$0")/.."
work=$(cd "$(mktemp -d)" && pwd -P)
trap 'chmod -R u+w "$work"; rm -rf "$work"' EXIT
mkdir "$work/home" "$work/repo"
git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - | tar -xf - -C "$work/repo"

clean() {
  env -i HOME="$work/home" USER="$(id -un)" LOGNAME="$(id -un)" SHELL=/bin/zsh TERM=xterm-256color \
    TMPDIR="${TMPDIR:-/tmp}" PATH=/usr/bin:/bin:/usr/sbin:/sbin "$@"
}
cd "$work/home"
if [ -n "${DOTFILES_BRANCH:-}" ]; then
  url=https://raw.githubusercontent.com/nachovizzo/dotfiles/$DOTFILES_BRANCH/install.sh
  clean sh -c "$(curl -fsSL "$url")" -- --branch "$DOTFILES_BRANCH"
else
  clean sh "$work/repo/install.sh" --source "$work/repo"
fi
clean sh "$work/repo/test/verify.sh"
