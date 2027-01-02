#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Fable 5)
# Clear Claude Code ephemera: chat transcripts, prompt history, plan/session caches,
# shell snapshots, telemetry, and daemon/agent-view state. Preserves credentials, settings,
# plugins, skills, commands, agents, hooks, statusline, backups, downloads, and per-project memory/
# of projects still present in ~/dev. A symlink in ~/dev counts by its target too, since Claude Code
# names the project dir after the resolved cwd.
set -eu

log()  { printf '%s\n' "$*"; }
warn() { printf 'warn: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd() { command -v "$1" >/dev/null 2>&1; }

need_cmd() { has_cmd "$1" || die "$1 is required"; }

usage() {
  cat <<'EOF'
Usage: prune.sh [dry-run | apply]
Preview by default. apply permanently deletes the listed kinds of data.
With Claude running, clean only inactive session files, keeping live IDs
and shared state. Close Claude and run the script from a shell for caches,
history, daemon data, private temporary files and orphan project directories.
Preserve credentials, settings, tools, backups and ~/dev project memory.
EOF
}

[ "$#" -le 1 ] || die "expected at most one option"
case "${1-dry-run}" in
  dry-run) apply=0 ;;
  apply) apply=1 ;;
  --help|-h) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

C="$HOME/.claude"
case "$HOME" in /?*) ;; *) die "invalid HOME" ;; esac
[ -d "$C" ] || die "$C not found"
[ ! -L "$C" ] || die "refusing a linked Claude home"
[ ! -L "$C/projects" ] || die "refusing linked projects"
[ ! -L "$C/sessions" ] || die "refusing linked session metadata"

# A session's output path identifies only the invoking client. Check all live
# registrations instead. Never open a project transcript to decide what to keep.
need_cmd pgrep
uid=$(id -u)
uuid='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
active=${CLAUDE_CODE_SESSION_ID:-}
pids=$(pgrep -u "$uid" -x claude || [ "$?" -eq 1 ]) || die "cannot check live Claude processes"
for pid in $pids; do
  [ -f "$C/sessions/$pid.json" ] || die "unidentified Claude process $pid, no cleanup"
done
for registration in "$C"/sessions/*.json; do
  [ -f "$registration" ] || continue
  [ ! -L "$registration" ] || die "refusing linked registration"
  pid=${registration##*/}
  pid=${pid%.json}
  case "$pid" in ''|*[!0-9]*) continue ;; esac
  kill -0 "$pid" 2>/dev/null || continue
  need_cmd jq
  sid=$(jq -er '.sessionId | strings' "$registration") || die "cannot identify Claude session $pid"
  printf '%s\n' "$sid" | grep -Eq "$uuid" || die "invalid Claude session ID"
  active="$active
$sid"
done
if [ -n "${CLAUDECODE:-}" ] && [ -z "$active" ]; then
  die "cannot identify the current Claude session"
fi

human_kb() {
  if [ "$1" -ge 1048576 ]; then awk -v k="$1" 'BEGIN{printf "%.1f GB", k/1048576}'
  elif [ "$1" -ge 1024 ]; then awk -v k="$1" 'BEGIN{printf "%.1f MB", k/1024}'
  else printf '%s KB' "$1"; fi
}

total_kb=0
clear_target() {
  [ -e "$1" ] || return 0
  [ ! -L "$1" ] || return 0
  size=$(du -sk "$1") || die "cannot measure $1"
  kb=$(printf '%s\n' "$size" | awk 'NR==1 {print $1}')
  if [ "$apply" = 0 ]; then
    printf '  %-10s %s\n' "$(human_kb "$kb")" "$1"
  else
    rm -rf -- "$1"
  fi
  total_kb=$((total_kb + kb))
}

proj_root="$C/projects"
dev_root="$HOME/dev"

# Claude Code names a project dir after its cwd with every non-alphanumeric byte turned into "-".
project_slug() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }

# Slug of $1, plus the slug of its resolved path when a symlink makes them differ.
live_slugs() {
  project_slug "$1"; printf '\n'
  real=$(readlink -f "$1" 2>/dev/null) || return 0
  [ -n "$real" ] && [ "$real" != "$1" ] && { project_slug "$real"; printf '\n'; }
  return 0
}

# Project dirs under $proj_root that match neither ~/dev nor a direct child of it, one path per line.
# A missing ~/dev yields nothing, so a moved or unmounted ~/dev cannot wipe every memory/.
list_orphan_projects() {
  [ -d "$proj_root" ] || return 0
  if [ ! -d "$dev_root" ]; then
    warn "$dev_root not found; skipping orphan project cleanup"
    return 0
  fi
  live=$(live_slugs "$dev_root")
  for d in "$dev_root"/*/; do
    [ -d "$d" ] || continue
    live="$live
$(live_slugs "${d%/}")"
  done
  for proj in "$proj_root"/*/; do
    [ -d "$proj" ] || continue
    proj="${proj%/}"
    printf '%s\n' "$live" | grep -qxF -- "${proj##*/}" || printf '%s\n' "$proj"
  done
}

if [ -n "$active" ]; then
  log "keeping live Claude sessions, shared state and temporary files"
  for dir in "$proj_root"/* "$C/file-history" "$C/session-env" "$C/tasks"; do
    [ -d "$dir" ] || continue
    [ ! -L "$dir" ] || continue
    for target in "$dir"/*; do
      key=${target##*/}
      key=${key%.jsonl}
      printf '%s\n' "$key" | grep -Eq "$uuid" || continue
      printf '%s\n' "$active" | grep -Fxq -- "$key" && continue
      clear_target "$target"
    done
  done
else
  orphan_projects=$(list_orphan_projects)
  if [ "$apply" = 1 ] && [ -d "$C/daemon" ]; then
    need_cmd claude
    claude daemon stop --any >/dev/null 2>&1 || die "cannot stop Claude daemon"
  fi
  for key in file-history session-env sessions plans paste-cache shell-snapshots \
    cache telemetry tasks daemon jobs history.jsonl stats-cache.json; do
    clear_target "$C/$key"
  done
  for dir in "$proj_root"/*; do
    [ -d "$dir" ] || continue
    [ ! -L "$dir" ] || continue
    if printf '%s\n' "$orphan_projects" | grep -qxF -- "$dir"; then
      if [ "$apply" = 0 ]; then warn "orphan project including memory: $dir"; fi
      clear_target "$dir"
    else
      for target in "$dir"/*; do
        [ "${target##*/}" = memory ] || clear_target "$target"
      done
    fi
  done
  if [ ! -L "$HOME/.cache" ]; then
    clear_target "$HOME/.cache/claude"
    clear_target "$HOME/.cache/claude-cli-nodejs"
  fi
  tmp_root=${TMPDIR:-/tmp}
  for base in "$HOME/tmp" "$tmp_root"; do
    [ ! -L "$base" ] || continue
    clear_target "$base/claude-$uid"
    clear_target "$base/claude-host-$uid"
    clear_target "$base/cc-daemon-$uid"
    [ "$base" != "$tmp_root" ] || break
  done
fi
if [ "$apply" = 0 ]; then
  log "preview: $(human_kb "$total_kb"). Use apply to delete."
else
  log "cleared $(human_kb "$total_kb")"
fi
