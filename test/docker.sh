#!/bin/sh
# Installs this clone, as it is on disk, in a clean container, as a user without sudo, then runs verify.sh.
# It installs a plain copy of the files git would commit (no .git, no ignored files), mounted read-only.
# Usage: test/docker.sh [image] [profile], default ubuntu:26.04 minimal
#   DOTFILES_BRANCH=name  install that branch from GitHub with the curl one-liner, instead of this clone
#   DOCKER_PLATFORM=linux/amd64  run another architecture, emulated
set -eu
image=${1:-ubuntu:26.04}
profile=${2:-minimal}
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
cd "$(dirname "$0")/.."
git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - 2>/dev/null | tar -xf - -C "$repo"
status=0
docker run --rm ${DOCKER_PLATFORM:+--platform "$DOCKER_PLATFORM"} -v "$repo:/dotfiles:ro" \
  -e PROFILE="$profile" -e BRANCH="${DOTFILES_BRANCH:-}" "$image" sh -c '
  set -e
  # What a bare server has, with the system python3 that ROS 2 uses. No git, zsh or tmux: the install brings them
  apt-get update -qq >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates locales python3 >/dev/null
  useradd -m -s /bin/bash robot
  if [ -n "$BRANCH" ]; then
    url=https://raw.githubusercontent.com/nachovizzo/dotfiles/$BRANCH/install.sh
    install="sh -c \"\$(curl -fsSL $url)\" -- --profile $PROFILE --branch $BRANCH"
  else
    install="sh /dotfiles/install.sh --profile $PROFILE --source /dotfiles"
  fi
  su - robot -c "$install && sh /dotfiles/test/verify.sh $PROFILE"
' || status=$?
exit $status
