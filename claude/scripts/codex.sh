#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Check, install, or remove the Codex CLI runtime the codex@openai-codex plugin needs.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. Install: sh ~/.claude/scripts/codex.sh install (Debian 13)"; }

usage() {
  cat <<'EOF'
Usage: codex.sh [install | remove]

(none)   Check for Codex CLI and Node.js 18.18+.
install  Debian 13 x86_64 only: install the latest Codex release binary,
         cosign-verified, into ~/.local/bin and enable the Claude plugin. Uses
         sudo only to apt install curl, nodejs or cosign when missing. Rerun to
         update. Afterwards run codex login (--device-auth when headless) and
         /codex:setup in a new Claude Code session.
remove   Disable the Claude plugin and delete ~/.local/bin/codex. Apt packages and
         ~/.codex stay.
EOF
}

need_debian13() {
  if [ "$(uname -m)" != x86_64 ] || ! grep -qx 'ID=debian' /etc/os-release 2>/dev/null \
    || ! grep -qx 'VERSION_ID="13"' /etc/os-release; then
    die "install supports only Debian 13 x86_64"
  fi
}

apt_missing() {
  pkgs=""
  for p in "$@"; do has_cmd "${p%%:*}" || pkgs="${pkgs} ${p#*:}"; done
  [ -n "${pkgs}" ] || return 0
  log "apt via sudo:${pkgs}"
  sudo apt-get update -q
  # shellcheck disable=SC2086
  sudo apt-get install -y -q ${pkgs}
}

install_codex() {
  need_debian13
  apt_missing curl:curl node:nodejs cosign:cosign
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
  mkdir -p "${HOME}/.local/bin"
  install -m 755 "${b}" "${HOME}/.local/bin/codex"
  claude plugin enable codex@openai-codex >/dev/null 2>&1 || log "enable the plugin: claude plugin enable codex@openai-codex"
  log "installed $("${HOME}/.local/bin/codex" --version). Next: codex login, then /codex:setup"
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  install) install_codex; exit 0 ;;
  remove)
    claude plugin disable codex@openai-codex >/dev/null 2>&1 || true
    rm -f "${HOME}/.local/bin/codex"; log "removed codex, plugin disabled"; exit 0 ;;
  '') ;;
  *) usage >&2; exit 2 ;;
esac

need_cmd codex
need_cmd node
node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 18 || (major === 18 && minor >= 18) ? 0 : 1)' \
  >/dev/null 2>&1 || die "Node.js 18.18+ required. Install: sh ~/.claude/scripts/codex.sh install (Debian 13)"
log 'Codex CLI and Node.js found.'
