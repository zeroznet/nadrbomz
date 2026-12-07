#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Check, install, or remove the Codex CLI runtime the codex@openai-codex plugin needs.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. Install: sh ~/.claude/scripts/codex.sh install (Debian 13, sudo)"; }

usage() {
  cat <<'EOF'
Usage: codex.sh [install | remove]

(none)   Check for Codex CLI and Node.js 18.18+.
install  Debian 13 x86_64 only: install nodejs and cosign via apt, then the latest
         Codex release binary, cosign-verified, into /usr/local/bin via sudo.
         Rerun to update. Afterwards run codex login (--device-auth when headless)
         and /codex:setup in a new Claude Code session.
remove   Delete /usr/local/bin/codex. Apt packages and ~/.codex stay.
EOF
}

need_debian13() {
  if [ "$(uname -m)" != x86_64 ] || ! grep -qx 'ID=debian' /etc/os-release 2>/dev/null \
    || ! grep -qx 'VERSION_ID="13"' /etc/os-release; then
    die "install supports only Debian 13 x86_64"
  fi
}

install_codex() {
  need_debian13
  sudo apt-get update -q
  sudo apt-get install -y -q curl nodejs cosign
  d="$(mktemp -d)"
  trap 'rm -rf "${d}"' EXIT HUP INT TERM
  cd "${d}"
  b=codex-x86_64-unknown-linux-musl
  rel=https://github.com/openai/codex/releases/latest/download
  curl -fsSLO "${rel}/${b}.tar.gz"
  curl -fsSLO "${rel}/${b}.sigstore"
  tar -xzf "${b}.tar.gz" "${b}"
  cosign verify-blob --bundle "${b}.sigstore" \
    --certificate-identity-regexp '^https://github\.com/openai/codex/\.github/workflows/rust-release\.yml@refs/tags/rust-v' \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "${b}"
  sudo install -m 755 "${b}" /usr/local/bin/codex
  log "installed $(/usr/local/bin/codex --version). Next: codex login, then /codex:setup"
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  install) install_codex; exit 0 ;;
  remove) sudo rm -f /usr/local/bin/codex; log "removed codex"; exit 0 ;;
  '') ;;
  *) usage >&2; exit 2 ;;
esac

need_cmd codex
need_cmd node
node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 18 || (major === 18 && minor >= 18) ? 0 : 1)' \
  >/dev/null 2>&1 || die "Node.js 18.18+ required. Install: sh ~/.claude/scripts/codex.sh install (Debian 13, sudo)"
log 'Codex CLI and Node.js found.'
