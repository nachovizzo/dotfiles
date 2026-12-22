#!/bin/sh
# The parts of /dotfiles-add that need no thinking. Usage: tool.sh STEP NAME, in this order:
#   where    shows where the tool can come from
#   start    makes a copy of the dotfiles on its own branch, to add the tool there, and prints its folder
#   ship     tests that copy in a clean container, opens a pull request, waits for CI, merges it and installs the tool
#            here. It stops at the first thing that fails, and can run again after a correction
# And when needed:
#   install  installs the merged tools here, when ship could not
#   cancel   deletes the copy and its branch, here and on GitHub
set -eu
[ $# = 2 ] || { sed -n '2,10s/^# //p' "$0" >&2; exit 2; }
step=$1 name=$2
repo=$(chezmoi execute-template '{{ .chezmoi.workingTree }}')
base=${DOTFILES_BASE:-main} # another branch, to test this script
branch=add-$name
copy=$(cd "${TMPDIR:-/tmp}" && pwd)/dotfiles-$branch
list=home/.chezmoidata/tools.toml

# get URL JQ-FILTER: prints nothing when the page does not exist
get() {
  curl -fsSL --max-time 30 "$1" 2>/dev/null | jq -r "$2"
}

where() {
  echo "In the list now: $(sed -n 's/^\([a-z][a-z0-9-]*\) = {.*/\1/p' "$repo/$list" | tr '\n' ' ')"
  echo "Homebrew"
  get "https://formulae.brew.sh/api/formula/$name.json" '"  \(.name) \(.versions.stable): \(.desc) \(.homepage)"'
  get "https://formulae.brew.sh/api/cask/$name.json" '"  app: \(.token) \(.version): \(.desc) \(.homepage)"'
  echo "conda-forge (needs linux-64 and linux-aarch64, or noarch)"
  # An old version can have more platforms than the newest one, so show only the newest one's
  get "https://api.anaconda.org/package/conda-forge/$name" '.latest_version as $newest |
    "  \(.name) \($newest): \(.summary) \(.dev_url // .url // "")",
    "  \([.files[] | select(.version == $newest) | .attrs.subdir] | unique | join(" "))"'
  echo "PyPI (needs wheels for macosx arm64, manylinux x86_64 and aarch64, or py3-none-any)"
  get "https://pypi.org/pypi/$name/json" '"  \(.info.name) \(.info.version): \(.info.summary)",
    "  \([.urls[] | select(.packagetype == "bdist_wheel") | .filename | split("-") | .[-1]] | unique | join(" "))"'
  echo "apt (needs noble and resolute)"
  curl -fsSL --max-time 30 "https://people.canonical.com/~ubuntu-archive/madison.cgi?package=$name&s=noble,resolute&text=on" || true
}

start() {
  git -C "$repo" fetch -q origin "$base"
  git -C "$repo" worktree add -q "$copy" -b "$branch" "origin/$base"
  echo "$copy"
}

ship() {
  cd "$copy"
  if docker info >/dev/null 2>&1; then
    echo "Testing in a clean container"
    test/docker.sh >"$copy.log" 2>&1 || { tail -40 "$copy.log"; echo "tool.sh: the container test failed"; exit 1; }
  else
    echo "Docker is not running here, so CI is the only test"
  fi

  line=$(git diff -U0 "origin/$base" -- "$list" | sed -n 's/^+\([^+]\)/\1/p')
  [ -n "$line" ] || { echo "tool.sh: nothing was added to $list"; exit 1; }
  if ! git diff --quiet; then
    git commit -q "$list" -m "Add $name" -m "Co-Authored-By: Claude <noreply@anthropic.com>"
  fi
  git push -q -u origin "$branch"
  if [ -z "$(gh pr list --head "$branch" --json number --jq '.[].number')" ]; then
    gh pr create --base "$base" --head "$branch" --title "Add $name" --body "$(printf '```toml\n%s\n```\n\n%s' "$line" \
      '🤖 Generated with [Claude Code](https://claude.com/claude-code)')"
  fi

  echo "Waiting for CI"
  run=
  while [ -z "$run" ]; do # GitHub needs some seconds to start it
    sleep 5
    run=$(gh run list --workflow CI --commit "$(git rev-parse HEAD)" --limit 1 --json databaseId --jq '.[].databaseId')
  done
  tries=0
  until gh run watch "$run" --interval 30 --exit-status >/dev/null 2>&1; do
    # A job without steps never started: GitHub had no free machine. That says nothing about the tool
    failed=$(gh run view "$run" --json jobs --jq '.jobs[] | select(.conclusion != "success" and (.steps | length) > 0).name')
    tries=$((tries + 1))
    if [ -n "$failed" ] || [ $tries = 5 ]; then
      gh run view "$run" --log-failed | cut -f1,3- | tail -60
      gh run view "$run" --json url,jobs --jq '.url, (.jobs[] | "\(.conclusion): \(.name)")'
      echo "tool.sh: CI failed, so nothing was merged"
      exit 1
    fi
    echo "GitHub had no free machine for a job, trying it again"
    gh run rerun "$run" --failed
    sleep 10
  done
  gh pr merge "$branch" --squash
  cancel
  install
}

# Only the tools: other changes that wait for a chezmoi apply keep waiting
install() {
  if [ "$(git -C "$repo" branch --show-current)" != "$base" ] || [ -n "$(git -C "$repo" status --porcelain)" ]; then
    echo "tool.sh: $name is merged but not installed here, because $repo has uncommitted changes or is not on $base"
    exit 1
  fi
  git -C "$repo" pull -q --ff-only origin "$base"
  # One at a time: given several, chezmoi takes them in alphabetical order, and the tools before their list
  if [ "$(uname -s)" = Darwin ]; then
    steps="$HOME/.Brewfile $HOME/.chezmoiscripts/10-tools.sh"
  else
    steps="$HOME/.chezmoiscripts/10-system-packages.sh $HOME/.pixi/manifests/pixi-global.toml $HOME/.chezmoiscripts/10-tools.sh"
  fi
  for step in $steps; do chezmoi apply --no-tty "$step"; done
  echo "$name is merged and installed"
}

cancel() {
  cd "$repo" # ship calls this from the copy
  git -C "$repo" worktree remove --force "$copy"
  git -C "$repo" branch -q -D "$branch"
  if git -C "$repo" ls-remote --exit-code --heads origin "$branch" >/dev/null; then
    git -C "$repo" push -q origin --delete "$branch"
  fi
}

case $step in
where | start | ship | install | cancel) "$step" ;;
*) echo "tool.sh: there is no step called $step" >&2; exit 2 ;;
esac
