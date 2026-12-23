#!/bin/sh
# Installs this clone, as it is on disk, in a clean container as a user with sudo, then runs verify.sh. It installs
# a plain copy of the files git would commit (no .git, no ignored files), mounted read-only.
# Usage: test/docker.sh [--shell] [image], default ubuntu:26.04
#   --shell                      then opens a shell there, to try things. Leaving it deletes the container
#   DOTFILES_BRANCH=name         install that branch from GitHub with the curl one-liner, instead of this clone
#   DOCKER_PLATFORM=linux/amd64  run another architecture, emulated
set -eu
shell=
if [ "${1:-}" = --shell ]; then shell=1; shift; fi
image=${1:-ubuntu:26.04}
cd "$(dirname "$0")/.."
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - 2>/dev/null | tar -xf - -C "$repo"
status=0
docker run --rm ${shell:+-it} ${DOCKER_PLATFORM:+--platform "$DOCKER_PLATFORM"} -v "$repo:/dotfiles:ro" \
  -e BRANCH="${DOTFILES_BRANCH:-}" -e OPEN_SHELL="$shell" "$image" sh -c '
  set -e
  # A fresh machine: a user with sudo, and the system python3 that ROS 2 uses. The install brings the rest
  apt-get update -qq >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo locales python3 >/dev/null
  useradd -m -s /bin/bash robot
  echo "robot ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/robot
  if [ -n "$BRANCH" ]; then
    url=https://raw.githubusercontent.com/nachovizzo/dotfiles/$BRANCH/install.sh
    # The two lines of the README, on a machine without curl
    install="command -v curl >/dev/null || { sudo apt-get update && sudo apt-get install -y curl; }
      sh -c \"\$(curl -fsSL $url)\" -- --branch $BRANCH"
  else
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl >/dev/null
    install="sh /dotfiles/install.sh --source /dotfiles"
  fi
  su - robot -c "$install"
  # From here on, as a fresh login: zsh, with the environment the dotfiles set up
  status=0
  su - robot -c "sh /dotfiles/test/verify.sh" || status=$?
  [ -z "$OPEN_SHELL" ] || su - robot
  exit $status
' || status=$?
exit $status
