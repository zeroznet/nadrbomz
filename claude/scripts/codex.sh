#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Check, install, or remove the Codex CLI.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'EOF'
Usage: codex.sh [install | remove]

(none)   Check for Codex on PATH.
install  Debian 13 x86_64 only: install the latest Codex release package,
         cosign-verified, into ~/.codex/packages/standalone, link it as
         ~/.local/bin/codex. Uses sudo only to apt install curl or cosign
         when missing. Rerun to update. Afterwards run codex login
         (--device-auth when headless).
remove   Delete ~/.local/bin/codex and the package.
         Apt packages and the rest of ~/.codex stay.
EOF
}

PKG_ROOT="${HOME}/.codex/packages/standalone"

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
  apt_missing curl:curl cosign:cosign
  d="$(mktemp -d)"
  trap 'rm -rf "${d}"' EXIT
  trap 'exit 1' HUP INT TERM
  cd "${d}"
  a=codex-package-x86_64-unknown-linux-musl.tar.gz
  rel=https://github.com/openai/codex/releases/latest/download
  curl -fsSLO "${rel}/${a}"
  curl -fsSLO "${rel}/${a}.sigstore"
  cosign verify-blob --bundle "${a}.sigstore" \
    --certificate-identity-regexp '^https://github\.com/openai/codex/\.github/workflows/rust-release\.yml@refs/tags/rust-v' \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    "${a}"
  mkdir pkg
  tar -xzf "${a}" -C pkg
  ver="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' pkg/codex-package.json)"
  [ -n "${ver}" ] || die "no version in codex-package.json"
  # Same layout as upstream install.sh, so codex finds its helpers next to the binary.
  rm -rf "${PKG_ROOT}/releases"
  mkdir -p "${PKG_ROOT}/releases" "${HOME}/.local/bin"
  mv pkg "${PKG_ROOT}/releases/${ver}-x86_64-unknown-linux-musl"
  ln -sfn "${PKG_ROOT}/releases/${ver}-x86_64-unknown-linux-musl" "${PKG_ROOT}/current"
  rm -f "${HOME}/.local/bin/codex"
  ln -s "${PKG_ROOT}/current/bin/codex" "${HOME}/.local/bin/codex"
  log "installed $("${HOME}/.local/bin/codex" --version). Next: codex login"
}

[ "$#" -le 1 ] || { usage >&2; exit 2; }
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  install) install_codex; exit 0 ;;
  remove)
    rm -rf "${HOME}/.local/bin/codex" "${PKG_ROOT}"; log "removed codex"; exit 0 ;;
  '') command -v codex || die "codex not found. Run sh ~/.claude/scripts/codex.sh install"; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
