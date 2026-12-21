#!/bin/sh
# Installs this clone, as it is on disk, in a clean container as a user with sudo, then runs verify.sh and the
# kiss-icp acceptance test. It installs a plain copy of the files git would commit (no .git, no ignored files),
# mounted read-only. The visualizer's screenshot lands in test/out/.
# Usage: test/docker.sh [image], default ubuntu:26.04
#   DOTFILES_BRANCH=name         install that branch from GitHub with the curl one-liner, instead of this clone
#   DOCKER_PLATFORM=linux/amd64  run another architecture, emulated
#   SKIP_KISS_ICP=1              only verify.sh
set -eu
image=${1:-ubuntu:26.04}
cd "$(dirname "$0")/.."
out=$(pwd)/test/out
mkdir -p "$out"
chmod 777 "$out"
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - 2>/dev/null | tar -xf - -C "$repo"
status=0
docker run --rm ${DOCKER_PLATFORM:+--platform "$DOCKER_PLATFORM"} -v "$repo:/dotfiles:ro" -v "$out:/out" \
  -e BRANCH="${DOTFILES_BRANCH:-}" -e SKIP_KISS_ICP="${SKIP_KISS_ICP:-}" "$image" sh -c '
  set -e
  # A fresh machine: a user with sudo, and the system python3 that ROS 2 uses. The install brings the rest
  apt-get update -qq >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates sudo locales python3 >/dev/null
  # What a desktop has and a container does not, for the visualizer: a display (Xvfb) and OpenGL (Mesa)
  if [ -z "$SKIP_KISS_ICP" ]; then
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xvfb imagemagick libgl1 libglx-mesa0 libegl1 \
      libxrandr2 libxinerama1 libxcursor1 libxi6 >/dev/null
  fi
  useradd -m -s /bin/bash robot
  echo "robot ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/robot
  if [ -n "$BRANCH" ]; then
    url=https://raw.githubusercontent.com/nachovizzo/dotfiles/$BRANCH/install.sh
    install="sh -c \"\$(curl -fsSL $url)\" -- --branch $BRANCH"
  else
    install="sh /dotfiles/install.sh --source /dotfiles"
  fi
  su - robot -c "$install"
  # From here on, as a fresh login: zsh, with the environment the dotfiles set up
  su - robot -c "sh /dotfiles/test/verify.sh"
  [ -n "$SKIP_KISS_ICP" ] || su - robot -c "sh /dotfiles/test/kiss-icp.sh /out"
' || status=$?
exit $status
