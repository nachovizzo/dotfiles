# Every tool in tools.toml starts and comes from the right place, and C++ and Python build with them
. ./lib.sh

# "command folder", one per line, for this system
tools=$(chezmoi execute-template '
{{- $mac := eq .chezmoi.os "darwin" }}
{{- $folders := dict "brew" "/opt/homebrew/bin" "pixi" (joinPath .chezmoi.homeDir ".pixi/bin") "uv" (joinPath .chezmoi.homeDir ".local/bin") "apt" "/usr/bin" }}
{{- range $name, $tool := .tools }}
{{-   $from := dig (ternary "macos" "linux" $mac) (dig "from" (ternary "brew" "pixi" $mac) $tool) $tool }}
{{-   if ne $from "none" }}{{ range dig "commands" (list $name) $tool }}{{ . }} {{ get $folders $from }}
{{     end }}{{ end }}
{{- end }}')
count=$(echo "$tools" | grep -c .)

# In every kind of shell: macOS changes the order of PATH in login shells
come_from_the_right_place() {
  wrong=$(for flags in -c -lc -lic; do
    env -i HOME="$HOME" TERM=xterm-256color PATH=/usr/bin:/bin:/usr/sbin:/sbin tools="$tools" flags=$flags zsh $flags '
      echo $tools | while read -r tool folder; do
        [[ $(whence -p $tool) = $folder/$tool ]] || echo "wrong in zsh $flags: $tool is $(whence -p $tool), not in $folder"
      done' 2>/dev/null | grep ^wrong
  done)
  [ -z "$wrong" ] || { echo "$wrong"; return 1; }
}

# Whatever a tool makes of --version, it must not be missing, crash or hang
start() {
  echo "$tools" | while read -r tool folder; do
    at_most 20 "$folder/$tool" --version >/dev/null 2>&1 </dev/null
    status=$?
    [ $status -lt 126 ] || echo "$tool stopped with status $status"
  done
}

# Only the tools' own commands reach PATH, not the python, node or perl that some of them bring
bring_nothing_else() {
  in_new_shell 'for name in python python3 node npm perl; do
    [[ $(whence -p $name) != ($HOME/.pixi|$HOME/.local)/* ]] || echo "$name is $(whence -p $name)"; done'
}
check "all $count tools come from the right place" come_from_the_right_place
check "all $count tools start" quiet start
check "Claude Code starts" at_most 20 "$HOME/.local/bin/claude" --version
check "Copilot CLI starts" in_new_shell copilot --version
check "they put nothing else in PATH" quiet bring_nothing_else

# C++
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
compiles_cpp() {
  mkdir "$work/cpp"
  printf '#include <iostream>\nint main() { std::cout << "built"; }\n' >"$work/cpp/main.cpp"
  printf 'cmake_minimum_required(VERSION 3.16)\nproject(hello CXX)\nadd_executable(hello main.cpp)\n' >"$work/cpp/CMakeLists.txt"
  cd "$work/cpp" && in_new_shell 'cm && cb' && [ "$(./build/hello)" = built ]
}
finds_only_system_libraries() { # nothing from the home folder, where pixi and uv keep their libraries
  mkdir "$work/libs"
  printf 'cmake_minimum_required(VERSION 3.16)\nproject(probe C)\nfind_package(ZLIB)\nfind_package(CURL)\nfind_package(OpenSSL)\n' \
    >"$work/libs/CMakeLists.txt"
  found=$(cd "$work/libs" && in_new_shell cmake -B build | grep -E 'Found (ZLIB|CURL|OpenSSL)')
  case $found in *"$HOME"*) echo "$found"; return 1 ;; esac
}
check "a C++ project builds with cm and cb" compiles_cpp
check "cmake finds only the system's libraries" finds_only_system_libraries

# Python: the system's python3 stays first in PATH, and everything of ours uses a Python from uv
python3_is_the_systems() {
  [ "$(uname -s)" = Linux ] && [ -x /usr/bin/python3 ] || return 0
  [ "$(in_new_shell whence -p python3)" = /usr/bin/python3 ]
}
python_is_the_newest() { # in an interactive zsh, outside any project
  version=$(cd "$work" && in_new_shell 'python -c "import sys; print(sys.version_info >= (3, 15))"' | tail -1)
  [ "$version" = True ] || { echo "python in zsh: $version"; return 1; }
}
tools_use_uvs_python() {
  for tool in "$HOME"/.local/share/uv/tools/*/; do
    python=$(readlink -f "$tool/bin/python")
    case $python in "$HOME/.local/share/uv/python/"*) ;; *) echo "$tool uses $python"; return 1 ;; esac
  done
}
check "python3 is the system's" python3_is_the_systems
check "python in zsh is uv's newest" python_is_the_newest
check "Python tools use a Python from uv" tools_use_uvs_python
exit $failed
