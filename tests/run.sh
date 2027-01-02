#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.6)
# Run every test at once and print each result. CI runs the same command. Needs zsh, shellcheck, jq and python3.
set -eu

cd "$(dirname "$0")/.."
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
trap 'exit 1' HUP INT TERM

git diff --quiet HEAD || echo "note: bootstrap tests the last commit, without the uncommitted changes"
for name in lint bootstrap prune; do
  { sh "tests/$name.sh" >"$logs/$name" 2>&1 && touch "$logs/$name.ok"; } &
done
{ python3 -B tests/statusline.py >"$logs/statusline" 2>&1 && touch "$logs/statusline.ok"; } &
wait

failed=0
for name in lint bootstrap prune statusline; do
  if [ -e "$logs/$name.ok" ]; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    cat "$logs/$name"
    failed=1
  fi
done
exit "$failed"
