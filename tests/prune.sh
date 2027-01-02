#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
# Run both prune scripts against a fake home with client stubs.
set -eu

sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
trap 'exit 1' HUP INT TERM
export HOME="$sandbox/home with spaces" TMPDIR="$sandbox/tmp" PATH="$sandbox/bin:/usr/bin:/bin"
export CODEX_HOME="$HOME/.codex"
unset CLAUDECODE CLAUDE_CODE_SESSION_ID
mkdir -p "$HOME" "$TMPDIR" "$sandbox/bin"
cat > "$sandbox/bin/codex" <<'EOF'
#!/usr/bin/env sh
set -eu
[ "$1" = delete ]
if [ "$2" = --help ]; then echo --force; exit 0; fi
[ "$2" = --force ]
[ "$#" = 3 ]
printf '%s\n' "$3" >> "$HOME/deletes"
[ "$3" != "${REFUSE:-}" ]
EOF
printf '#!/usr/bin/env sh\nexit 1\n' > "$sandbox/bin/pgrep"
printf '#!/usr/bin/env sh\nexit 1\n' > "$sandbox/bin/claude"
chmod +x "$sandbox"/bin/*

a=00000000-0000-4000-8000-000000000001
b=00000000-0000-4000-8000-000000000002
c=00000000-0000-4000-8000-000000000003
d=00000000-0000-4000-8000-000000000004
export CODEX_THREAD_ID="$a"
live="$CODEX_HOME/sessions/2026/01/01"
archive="$CODEX_HOME/archived_sessions"
locks="$CODEX_HOME/thread-writer-locks"
mkdir -p "$live" "$archive" "$locks"
r=rollout-2026-01-01T10-00-00
touch "$live/$r-$a.jsonl" "$live/$r-$b.jsonl" "$locks/$b.lock" "$live/$r-$c.jsonl" \
  "$live/$r-${c}_$b.jsonl" "$archive/$r-$d.jsonl" "$archive/$r-invalid.jsonl" "$CODEX_HOME/auth.json"
cx=codex/prune/prune.sh
cc=claude/scripts/prune.sh
for script in "$cx" "$cc"; do
  if sh "$script" apply extra; then exit 1; fi
  if sh "$script" --apply; then exit 1; fi
done
sh "$cx" > "$HOME/preview"
sh "$cx" dry-run | cmp - "$HOME/preview"
test ! -e "$HOME/deletes"
sh "$cx" apply
printf '%s\n' "$c" "$d" | cmp - "$HOME/deletes"
test -f "$CODEX_HOME/auth.json"
if REFUSE="$c" sh "$cx" apply; then exit 1; fi
test -f "$live/$r-$c.jsonl"
mv "$locks" "$locks.off"
if sh "$cx" apply; then exit 1; fi

root="$HOME/.claude"
proj="$root/projects/test"
mkdir -p "$root/sessions" "$proj/memory" "$root/tasks/$a" "$root/tasks/$c" "$root/cache"
touch "$proj/$a.jsonl" "$proj/$b.jsonl" "$proj/$c.jsonl" "$proj/memory/index" "$root/settings.json"
printf '{"sessionId":"%s"}\n' "$b" > "$root/sessions/$$.json"
export CLAUDE_CODE_SESSION_ID="$a"
sh "$cc" > "$HOME/preview"
sh "$cc" dry-run | cmp - "$HOME/preview"
test -f "$proj/$c.jsonl"
sh "$cc" apply
test ! -e "$proj/$c.jsonl"
test ! -d "$root/tasks/$c"
test -d "$root/cache"
test -d "$root/tasks/$a"
test -f "$proj/$a.jsonl"
test -f "$proj/$b.jsonl"
echo '{}' > "$root/sessions/$$.json"
if sh "$cc" apply; then exit 1; fi
test -f "$proj/$b.jsonl"
unset CLAUDE_CODE_SESSION_ID
rm "$root/sessions/$$.json"
cache="$HOME/.cache/claude-cli-nodejs"
host_tmp="$HOME/tmp/claude-host-$(id -u)"
mkdir -p "$cache" "$host_tmp"
sh "$cc" apply
test ! -e "$cache"
test ! -e "$host_tmp"
test -f "$proj/memory/index"
test -f "$root/settings.json"
test ! -d "$root/cache"
test ! -f "$proj/$a.jsonl"
mkdir -p "$HOME/dev"
sh "$cc" apply
test ! -d "$proj"
