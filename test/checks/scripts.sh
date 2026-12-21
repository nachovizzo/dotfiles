# My own commands, without a network, a mount or big programs
. ./lib.sh
work=$(cd "$(mktemp -d)" && pwd -P)
trap 'tmux -L scripts-$$ kill-server 2>/dev/null; rm -rf "$work"' EXIT
fake=$work/fake; mkdir "$fake" # instead of the real clipboard, browser and Docker
for name in pbcopy xclip; do printf '#!/bin/sh\ncat >"%s/clipboard"\n' "$work" >"$fake/$name"; done
for name in open xdg-open docker; do printf '#!/bin/sh\necho "$@" >"%s/%s"\n' "$work" ran >"$fake/$name"; done
chmod +x "$fake"/*
export PATH="$fake:$PATH" DISPLAY=:0
unset SSH_CONNECTION TMUX WAYLAND_DISPLAY

is() { [ "$1" = "$2" ] || { echo "expected: $2"; echo "got:      $1"; return 1; }; }
folder() { rm -rf "$work/a folder"; mkdir "$work/a folder"; cd "$work/a folder"; }

are_valid() { for file in "$HOME"/.local/bin/*; do case $(head -c 20 "$file" | head -1) in '#!/bin/sh' | *'env bash') bash -n "$file" || return 1 ;; esac; done; }
remotes() {
  folder; git init -q; git remote add origin git@github.com:me/repo.git
  get_remote; is "$(cat "$work/clipboard")" git@github.com:me/repo.git || return
  for url in git@github.com:me/repo.git ssh://git@github.com:22/me/repo.git https://github.com/me/repo.git; do
    git remote set-url origin "$url"; open_remote; is "$(cat "$work/ran")" https://github.com/me/repo || return
  done
}
copies_paths() { folder; : >'my file'; grab 'my file'; is "$(cat "$work/clipboard")" "$work/a folder/my file"; }
replaces() { # with characters that mean something to sed, perl and grep
  folder; git init -q; echo skip >.gitignore; echo 'a/b.*$x' >'my file'; echo 'a/b.*$x' >skip; echo 'a/bcc$x' >other
  replace_word 'b.*$x' '&/$1\n' >/dev/null; is "$(cat 'my file' skip other | tr '\n' ' ')" 'a/&/$1\n a/b.*$x a/bcc$x '
}
finds_cpp() { folder; mkdir build src; : >src/a.cpp; : >src/b.hpp; : >build/c.cpp; is "$(cpp_sources | sed 's,^\./,,' | sort | tr '\n' ' ')" 'src/a.cpp src/b.hpp '; }
lists_includes() {
  folder; printf '#include <a.h>\n  #include "b.h" // why\n#include <a.h>\n' >a.cpp; echo 'import os' >a.py
  is "$(check_includes | wc -l | tr -d ' ') $(check_imports)" '2 import os'
}
merges() {
  folder; mkdir -p build/a build/b; echo '[{"file":"a"}]' >build/a/compile_commands.json; echo '[{"file":"b"}]' >build/b/compile_commands.json
  merge_compile_commands >/dev/null && merge_compile_commands >/dev/null && is "$(jq -r '.[].file' compile_commands.json | sort | tr '\n' ' ')" 'a b '
}
zips() { folder; mkdir 'my things'; echo x >'my things/x'; zip_folder 'my things/' >/dev/null 2>&1 && ouch list 'my things.zip' 2>/dev/null | grep -q x; }
runs_docker() { folder; run_docker_cwd image ls; is "$(cat "$work/ran")" "run --rm -it -u $(id -u):$(id -g) -v $PWD:/workspace -w /workspace image ls"; }
copies_or_complains() { # over SSH without a terminal nothing can be copied, and it has to say so
  SSH_CONNECTION=x perl -MPOSIX -e 'fork and do { wait; exit $? >> 8 }; setsid; exec "sh -c \"echo x | xcopy\""' 2>&1 | grep -q 'no clipboard'
}
waits_for_a_port() {
  python3 -c 'import socket, time; s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(); print(s.getsockname()[1], flush=True); time.sleep(20)' >"$work/port" &
  server=$!; while [ ! -s "$work/port" ]; do sleep 0.1; done
  SSH_CONNECTION=x ping_till_alive -p "$(cat "$work/port")" -t 10 127.0.0.1; up=$?
  kill $server; wait $server 2>/dev/null
  SSH_CONNECTION=x ping_till_alive -p "$(cat "$work/port")" -t 1 127.0.0.1; is "$up $?" '0 1'
}
mount_remote_explains() {
  mount_remote -l; mount_remote nonsense; is $? 2 || return
  mount_remote nobody@127.0.0.1:/tmp "$work/mnt"; is $? 1
}
builds_a_project() { # what create_cpp_project copies, and its session in tmux
  cp -R ~/.templates/cpp_project "$work/project" && cd "$work/project" && is "$(./build_and_run.sh)" 'Ready to hack!' &&
    tmuxinator debug -p .tmuxinator.yml | grep -q entr
}

check "scripts are valid" are_valid
check "get_remote and open_remote" remotes
check "grab" copies_paths
check "xcopy says when it cannot copy" copies_or_complains
check "replace_word" replaces
check "cpp_sources" finds_cpp
check "check_includes and check_imports" lists_includes
check "merge_compile_commands" merges
check "zip_folder" zips
check "run_docker_cwd" runs_docker
check "ping_till_alive" waits_for_a_port
check "mount_remote says what is wrong" mount_remote_explains
check "the C++ template builds and runs" builds_a_project
for name in video shrinkpdf ping_till_alive mount_remote; do check "$name -h" "$name" -h; done
exit $failed
