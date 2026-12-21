#!/bin/sh
# System packages. Everything else comes from pixi, which has newer versions. Here only:
#  - the build toolchain (compiler, make, pkg-config): what it builds must match the system's libraries, and ROS 2
#    is built with it too. The newest cmake and ninja are uv tools, see run_onchange_after_30-python-tools.sh; apt's
#    cmake stays in /usr/bin for projects too old for it
#  - zsh: a login shell must be in /etc/shells, and pixi's is the same version
#  - curl and unzip, needed before pixi, and xclip and xsel, the same version everywhere
# On macOS, the toolchain is the Xcode Command Line Tools, and the rest comes with the system.
# The only step that needs root, and only when a package is missing: on a machine that has them all, no sudo is
# needed. Runs again when this file changes.
set -eu
packages="build-essential cmake pkg-config curl unzip zsh xclip xsel"

if [ "$(uname -s)" = Darwin ]; then
  if xcode-select -p >/dev/null 2>&1; then
    exit 0
  fi
  echo "system packages: installing the Xcode Command Line Tools, this takes a while"
  # xcode-select --install opens a dialog. With this file, softwareupdate offers them in the terminal instead
  flag=/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
  touch "$flag"
  trap 'rm -f "$flag"' EXIT
  label=$(softwareupdate --list 2>/dev/null | sed -n 's/^\* Label: \(Command Line Tools.*\)$/\1/p' | sort -V | tail -1)
  if [ -z "$label" ]; then
    echo "system packages: softwareupdate has no Command Line Tools. Run xcode-select --install, then install again" >&2
    exit 1
  fi
  sudo softwareupdate --install "$label"
  xcode-select -p >/dev/null
  exit 0
fi
if ! command -v apt-get >/dev/null 2>&1; then
  echo "system packages: only Debian and Ubuntu (apt) are supported" >&2
  exit 1
fi

missing=
for package in $packages; do
  dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'ok installed' || missing="$missing $package"
done
if [ -n "$missing" ]; then
  if [ "$(id -u)" = 0 ]; then
    sudo=
  elif command -v sudo >/dev/null 2>&1; then
    sudo=sudo
  else
    echo "system packages: missing$missing, and there is no sudo to install them. Ask an admin to run:" >&2
    echo "  sudo apt-get install$missing" >&2
    exit 1
  fi
  echo "system packages: installing$missing"
  $sudo apt-get update -qq
  # shellcheck disable=SC2086 # one argument per package
  $sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends $missing
fi

# zsh as the login shell, where sudo allows it without a password. Elsewhere ~/.profile switches to zsh
user=$(id -un)
zsh=$(command -v zsh)
if [ "$(getent passwd "$user" | cut -d: -f7)" != "$zsh" ]; then
  if [ "$(id -u)" = 0 ]; then
    chsh -s "$zsh" "$user"
  elif sudo -n true 2>/dev/null; then
    sudo chsh -s "$zsh" "$user"
  fi
fi
