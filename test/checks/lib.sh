# Helpers for the checks in this folder: . ./lib.sh at the top, and exit $failed at the end
set -u
failed=0

check() { # name, command...: the command must succeed. Shows its output when it does not
  name=$1; shift
  if out=$("$@" 2>&1); then
    echo "ok    $name"
  else
    echo "FAIL  $name"; echo "$out" | sed 's/^/      /'; failed=1
  fi
}

quiet() { # command...: must succeed without printing anything
  out=$("$@" 2>&1) || { echo "$out"; return 1; }
  [ -z "$out" ] || { echo "$out"; return 1; }
}

in_terminal() { # command...: runs it in a terminal, which interactive programs need
  if [ "$(uname -s)" = Darwin ]; then
    # Another script command there. It also prints ^D and backspaces when its input ends
    script -q /dev/null sh -c "$*" </dev/null | tr -d '\b\r' | sed 's/^^D//'
  else
    script -qec "$*" /dev/null
  fi
}

at_most() { # seconds, command...: stops it when it takes longer. macOS has no timeout command
  perl -e 'alarm shift; exec @ARGV or exit 127' "$@"
}

in_new_shell() { # zsh code...: runs it like a new terminal would, with nothing from this shell's environment
  env -i HOME="$HOME" USER="$(id -un)" TERM=xterm-256color PATH=/usr/bin:/bin:/usr/sbin:/sbin zsh -lic "$*" 2>/dev/null
}
