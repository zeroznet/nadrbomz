#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
# Check, install, or remove the OpenCode CLI.
set -eu

log() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd() { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. Install $2 first."; }

usage() {
  cat <<'HELP'
Usage: opencode.sh [install | remove]

(none)   Check for OpenCode on PATH.
install  Install or update the latest stable OpenCode 2 on Debian 13 x86_64.
         Requires curl or fetch, jq, tar and sha256sum.
remove   Remove the standalone binary and its link. Keep config and user data.
HELP
}

bin="$HOME/.opencode/bin/opencode"
link="$HOME/.local/bin/opencode"

check_link() {
  if [ -L "$link" ]; then
    [ "$(readlink "$link")" = "$bin" ] || die "$link points elsewhere"
  elif [ -e "$link" ]; then
    die "$link already exists and is not a symlink"
  elif [ -e "$bin" ] || [ -L "$bin" ]; then
    die "$bin exists without its managed link"
  fi
}

download() {
  if has_cmd curl; then
    curl -fsSL -o "$2" "$1"
  else
    need_cmd fetch curl
    fetch -q -o "$2" "$1"
  fi
}

install_opencode() {
  check_link
  need_cmd jq jq
  need_cmd tar tar
  need_cmd sha256sum coreutils
  asset=opencode-linux-x64.tar.gz
  if ! grep -qw avx2 /proc/cpuinfo; then
    asset=opencode-linux-x64-baseline.tar.gz
  fi
  mkdir -p "$HOME/.local/bin" "$HOME/.opencode/bin"
  tmp="$(mktemp -d "$HOME/.opencode/bin/.install.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 1' HUP INT TERM
  download https://api.github.com/repos/anomalyco/opencode/releases/latest "$tmp/release"
  tag="$(jq -er '.tag_name | select(test("^v2[.][0-9]+[.][0-9]+$"))' "$tmp/release")" ||
    die "expected a stable OpenCode 2 release"
  digest="$(jq -er --arg name "$asset" '.assets[] | select(.name == $name) | .digest |
    select(test("^sha256:[a-f0-9]{64}$"))' "$tmp/release")" || die "missing SHA-256 for $asset"
  download "https://github.com/anomalyco/opencode/releases/download/$tag/$asset" "$tmp/archive"
  printf '%s  %s\n' "${digest#sha256:}" "$tmp/archive" | sha256sum -c - || die "invalid $asset"
  tar -xzf "$tmp/archive" -C "$tmp" opencode
  if [ ! -f "$tmp/opencode" ] || [ -L "$tmp/opencode" ]; then die "invalid OpenCode binary"; fi
  chmod 755 "$tmp/opencode"
  mv -fT "$tmp/opencode" "$bin"
  if [ ! -L "$link" ]; then ln -s "$bin" "$link"; fi
  log "Installed OpenCode $tag. Rerun nadrbomz to deploy the OpenCode settings."
}

[ "$#" -le 1 ] || { usage >&2; exit 2; }
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  '') command -v opencode || die "opencode not found. Run sh ~/.claude/scripts/opencode.sh install"; exit 0 ;;
  install)
    if [ "$(uname -m)" != x86_64 ] || ! grep -qx 'ID=debian' /etc/os-release 2>/dev/null ||
        ! grep -qx 'VERSION_ID="13"' /etc/os-release; then
      die "install supports only Debian 13 x86_64"
    fi ;;
  remove) ;;
  *) usage >&2; exit 2 ;;
esac

if [ "$1" = install ]; then
  install_opencode
else
  check_link
  rm -f "$link" "$bin"
  log "Removed OpenCode."
fi
