#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.6)
# Check the sources without running them: shell and config syntax, the banner and the shared ignore block.
set -eu

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

shellcheck -s sh nadrbomz.sh ssh-key-ensure_zero wt-connect_zero claude/scripts/*.sh codex/prune/prune.sh tests/*.sh
shellcheck -s bash claude/statusline-command.sh

# The rc files are sourced, not run, and lean on host-specific branches and
# dynamic sources shellcheck cannot follow, so parsing them is the gate.
for file in zshrc_zero zshenv_zero shell_aliases_zero; do zsh -n "$file"; done
for file in bashrc_zero shell_aliases_zero; do bash -n "$file"; done
jq empty claude/settings.json opencode/cli.json opencode/opencode.json

# Render next to a copy of the intro, so a stale banner in the repo stays as it is.
mkdir "$tmp/assets"
cp nadrbomz.sh "$tmp/"
cp assets/render-cracktro.py "$tmp/assets/"
python3 -B "$tmp/assets/render-cracktro.py" >/dev/null
cmp "$tmp/assets/cracktro.svg" assets/cracktro.svg ||
  die "assets/cracktro.svg is stale; run python3 assets/render-cracktro.py and commit it"

sed '1,/^$/d' gitignore_zero >"$tmp/ignore"
head -n "$(wc -l <"$tmp/ignore")" .gitignore | diff -u "$tmp/ignore" - ||
  die ".gitignore does not start with the block from gitignore_zero"
