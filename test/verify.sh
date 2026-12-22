#!/bin/sh
# Checks an installed machine: runs every file in test/checks at the same time, then checks that the files match the
# repo and that installing again changes nothing.
# Usage: test/verify.sh [name...], for example test/verify.sh tools nvim, to run only those checks
set -u
. "$HOME/.config/shell/env.sh"
cd "$(dirname "$0")/checks"
[ $# -gt 0 ] || set -- $(ls | grep -vE '^(lib|repo).sh$' | sed 's/\.sh$//') repo
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

for name in "$@"; do
  [ "$name" != repo ] || continue
  { sh "./$name.sh" >"$out/$name" 2>&1; echo $? >"$out/$name.status"; } &
done
wait
failed=0
for name in "$@"; do
  # After the others, which may write caches in the home folder
  if [ "$name" = repo ]; then sh ./repo.sh >"$out/repo" 2>&1; echo $? >"$out/repo.status"; fi
  echo "== $name"
  cat "$out/$name"
  [ "$(cat "$out/$name.status")" = 0 ] || failed=1
done
exit $failed
