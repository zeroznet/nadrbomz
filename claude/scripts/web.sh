#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.6)
# Check, install, or remove the website tools: Node.js, Cloudflare's cf CLI,
# the Playwright MCP server with Chromium, and the Impeccable design skill.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'HELP'
Usage: web.sh [install | remove]

(none)   Print what is installed. Fails when something is missing.
install  Debian 13 x86_64 only. Rerun to update. Installs:
         - the latest Node.js LTS (GPG-signed checksums) with npm into
           ~/.local/share/node, linked in ~/.local/bin
         - cf from npm, its only official Linux package besides Homebrew,
           into the same directory
         - playwright-mcp from npm, there too, since it has no standalone
           binary. It drives Debian's chromium for the OpenCode MCP server.
         - the latest stable Impeccable release (GitHub SHA-256) for Claude
           Code, and for Codex where codex exists. Its edit hook is left out.
         Uses sudo only to apt install chromium, curl, gpgv, jq or unzip when
         missing.
         Afterwards run cf auth login.
remove   Delete all of the above. apt packages, logins, settings and the
         browser profile stay.
HELP
}

BIN="${HOME}/.local/bin"
SHARE="${HOME}/.local/share"
NODE_DIR="${SHARE}/node"
SKILL_CLAUDE="${HOME}/.claude/skills/impeccable"
SKILL_CODEX="${HOME}/.agents/skills/impeccable"

need_debian13() {
  if [ "$(uname -m)" != x86_64 ] || ! grep -qx 'ID=debian' /etc/os-release 2>/dev/null \
    || ! grep -qx 'VERSION_ID="13"' /etc/os-release; then
    die "$1 supports only Debian 13 x86_64"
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

# Refuse to touch a node, npm, npx, cf or playwright-mcp that something else put there.
check_links() {
  for c in node npm npx cf playwright-mcp; do
    if [ -L "${BIN}/${c}" ]; then
      [ "$(readlink "${BIN}/${c}")" = "${NODE_DIR}/bin/${c}" ] || die "${BIN}/${c} points elsewhere"
    elif [ -e "${BIN}/${c}" ]; then
      die "${BIN}/${c} already exists and is not a symlink"
    fi
  done
}

# Everything is downloaded, checked and started in ${tmp} before the old copy goes.
fetch_node() {
  ver="$(curl -fsSL https://nodejs.org/dist/index.json |
    jq -er '[.[] | select(.lts)][0].version | select(test("^v[0-9]+[.][0-9]+[.][0-9]+$"))')" ||
    die "no Node.js LTS release found"
  tgz="node-${ver}-linux-x64.tar.gz"
  curl -fsSL -o "${tmp}/keys.kbx" https://github.com/nodejs/release-keys/raw/HEAD/gpg-only-active-keys/pubring.kbx
  curl -fsSL -o "${tmp}/sums.asc" "https://nodejs.org/dist/${ver}/SHASUMS256.txt.asc"
  curl -fsSL -o "${tmp}/${tgz}" "https://nodejs.org/dist/${ver}/${tgz}"
  gpgv -q --keyring "${tmp}/keys.kbx" --output "${tmp}/verified" <"${tmp}/sums.asc" || die "bad signature on Node.js ${ver}"
  grep "  ${tgz}\$" "${tmp}/verified" >"${tmp}/sum" || die "no checksum for ${tgz}"
  (cd "${tmp}" && sha256sum -c sum) || die "invalid ${tgz}"
  mkdir "${tmp}/node"
  tar -xzf "${tmp}/${tgz}" -C "${tmp}/node" --strip-components=1
}

fetch_npm() {
  PATH="${tmp}/node/bin:${PATH}" npm install --global --prefix "${tmp}/node" --cache "${tmp}/npm" \
    --ignore-scripts --no-audit --no-fund --loglevel=error cf @playwright/mcp
  for c in cf playwright-mcp; do
    PATH="${tmp}/node/bin:${PATH}" "${c}" --version >/dev/null || die "${c} does not start"
  done
}

fetch_impeccable() {
  curl -fsSL -o "${tmp}/releases" 'https://api.github.com/repos/pbakaus/impeccable/releases?per_page=100'
  # The repo also releases its engine, CLI and extension, so "latest" may be any of them.
  asset="$(jq -er '[.[] | select((.prerelease or .draft | not) and (.tag_name | test("^skill-v[0-9.]+$")))][0]
    | .assets[] | select(.name == "universal.zip") | select(.digest | test("^sha256:[a-f0-9]{64}$"))
    | "\(.digest[7:]) \(.browser_download_url)"' "${tmp}/releases")" || die "no stable Impeccable skill release found"
  curl -fsSL -o "${tmp}/impeccable.zip" "${asset#* }"
  printf '%s  %s\n' "${asset%% *}" "${tmp}/impeccable.zip" | sha256sum -c - || die "invalid Impeccable archive"
  mkdir "${tmp}/imp"
  unzip -q "${tmp}/impeccable.zip" -d "${tmp}/imp"
  for f in .claude/skills/impeccable/SKILL.md .agents/skills/impeccable/SKILL.md; do
    [ -f "${tmp}/imp/${f}" ] || die "Impeccable archive has no ${f}"
  done
}

remove_impeccable() {
  rm -rf "${SKILL_CLAUDE}" "${SKILL_CODEX}"
  rm -f "${HOME}/.claude/agents"/impeccable-*.md "${HOME}/.codex/agents"/impeccable_*.toml
}

# Claude Code and Codex get their own builds: commands and agent names differ.
place_impeccable() {
  remove_impeccable
  mkdir -p "${HOME}/.claude/skills" "${HOME}/.claude/agents"
  cp -r "${tmp}/imp/.claude/skills/impeccable" "${SKILL_CLAUDE}"
  cp "${tmp}/imp/.claude/agents"/impeccable-*.md "${HOME}/.claude/agents/"
  if has_cmd codex; then
    mkdir -p "${HOME}/.agents/skills" "${HOME}/.codex/agents"
    cp -r "${tmp}/imp/.agents/skills/impeccable" "${SKILL_CODEX}"
    cp "${tmp}/imp/.codex/agents"/impeccable_*.toml "${HOME}/.codex/agents/"
  fi
}

install_web() {
  need_debian13 install
  check_links
  apt_missing chromium:chromium curl:curl gpgv:gpgv jq:jq unzip:unzip
  mkdir -p "${BIN}" "${SHARE}"
  tmp="$(mktemp -d "${SHARE}/.web.XXXXXX")"
  trap 'rm -rf "${tmp}"' EXIT
  trap 'exit 1' HUP INT TERM
  fetch_node
  fetch_npm
  fetch_impeccable
  rm -rf "${NODE_DIR}"
  mv "${tmp}/node" "${NODE_DIR}"
  for c in node npm npx cf playwright-mcp; do ln -sfn "${NODE_DIR}/bin/${c}" "${BIN}/${c}"; done
  place_impeccable
  show
  log "Next: cf auth login"
}

show() {
  missing=""
  for c in node npm cf playwright-mcp; do
    if [ -x "${NODE_DIR}/bin/${c}" ]; then
      log "${c} $(PATH="${NODE_DIR}/bin:${PATH}" "${c}" --version | tail -n 1)"
    else
      missing="${missing} ${c}"
    fi
  done
  if has_cmd chromium; then
    log "$(chromium --version | tail -n 1)"
  else
    missing="${missing} chromium"
  fi
  if [ -f "${SKILL_CLAUDE}/SKILL.md" ]; then
    log "impeccable $(sed -n 's/^version: *//p' "${SKILL_CLAUDE}/SKILL.md")"
  else
    missing="${missing} impeccable"
  fi
  [ -z "${missing}" ] || die "not found:${missing}. Install: sh ~/.claude/scripts/web.sh install (Debian 13)"
}

[ "$#" -le 1 ] || { usage >&2; exit 2; }
case "${1:-}" in
  -h|--help) usage ;;
  '') show ;;
  install) install_web ;;
  remove)
    check_links
    for c in node npm npx cf playwright-mcp; do rm -f "${BIN}/${c}"; done
    rm -rf "${NODE_DIR}" "${HOME}/.impeccable/bin"
    remove_impeccable
    log "removed Node.js, cf, playwright-mcp and Impeccable" ;;
  *) usage >&2; exit 2 ;;
esac
