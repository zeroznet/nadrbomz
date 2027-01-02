#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
# Preview or delete inactive local Codex sessions through codex delete.
set -eu

log() { printf '%s\n' "$*"; }
warn() { printf 'warn: %s\n' "$*" >&2; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd() { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 is required"; }

usage() {
  cat <<'EOF'
Usage: prune.sh [dry-run | apply]
Preview local Codex sessions, including archives. apply permanently deletes
inactive sessions via codex delete. Keep current and writer-locked sessions.
Never edit the history index, SQLite databases, settings or credentials by hand.
EOF
}

[ "$#" -le 1 ] || die "expected at most one option"
case "${1-dry-run}" in
  --help|-h) usage; exit 0 ;;
  dry-run) apply=0 ;;
  apply) apply=1 ;;
  *) usage >&2; exit 2 ;;
esac

root=${CODEX_HOME:-"$HOME/.codex"}
case "$root" in /*) ;; *) die "CODEX_HOME must be absolute" ;; esac
[ "$root" != / ] || die "invalid Codex home"
[ -d "$root" ] || die "Codex home not found"
locks="$root/thread-writer-locks"
[ -d "$locks" ] || die "no writer locks directory, cannot identify active sessions"
if [ "$apply" = 1 ]; then
  need_cmd codex
  codex delete --help | grep -q -e '--force' || die "codex delete --force is required"
fi

# A session can have several rollout segments. Only the first UUID names the session.
# Use filenames alone. The CLI owns database updates and checks live writers again.
ids=$(mktemp)
trap 'rm -f "$ids"' EXIT
trap 'exit 1' HUP INT TERM
uuid='[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
for dir in "$root/sessions" "$root/archived_sessions"; do
  [ -d "$dir" ] || continue
  find "$dir" -type f -name 'rollout-*.jsonl' -exec sh -c '
    for file do printf "%s\n" "${file##*/}"; done
  ' sh {} + >>"$ids"
done
matches=$(sed -nE "s/^rollout-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}-($uuid)(_$uuid)?\\.jsonl$/\\1/p" "$ids" | sort -u)
count=0
kept=0
failed=0
for id in $matches; do
  if [ "$id" = "${CODEX_THREAD_ID:-}" ] || [ -e "$locks/$id.lock" ]; then
    kept=$((kept + 1))
    continue
  fi
  if [ "$apply" = 0 ]; then
    log "would delete $id"
  elif ! codex delete --force "$id" </dev/null >/dev/null; then
    warn "could not delete $id"
    failed=$((failed + 1))
    continue
  fi
  count=$((count + 1))
done
if [ "$apply" = 0 ]; then
  log "preview: $count sessions, $kept protected. Use apply to delete."
else
  log "deleted $count sessions, $kept protected, $failed failed"
fi
[ "$failed" -eq 0 ]
