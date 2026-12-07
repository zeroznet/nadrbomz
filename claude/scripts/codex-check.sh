#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Check the official Codex plugin's local dependencies without installing anything.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. Install steps: sh ~/.claude/scripts/codex-check.sh --help"; }

usage() {
  cat <<'EOF'
Usage: codex-check.sh [--help]

Checks for Codex CLI and Node.js 18.18+. Does not install tools, sign in,
or start a model request. The official codex@openai-codex plugin handles
reviews and delegation; no local /codex skill is needed.

Run the matching install commands yourself. Never install through npm, pip or uv.

Debian/Ubuntu/WSL (Node.js and download tools):
  sudo apt update
  sudo apt install nodejs gh

Linux x86_64/aarch64 (official release binary, verified before installation):
Requires gh and Cosign. Cosign installation: https://docs.sigstore.dev/cosign/system_config/installation/
  (set -eu
   case "$(uname -m)" in
     x86_64) arch=x86_64 ;;
     aarch64|arm64) arch=aarch64 ;;
     *) printf 'Unsupported Linux architecture\n' >&2; exit 1 ;;
   esac
   d=$(mktemp -d)
   trap 'rm -rf "$d"' EXIT HUP INT TERM
   tag=$(gh api repos/openai/codex/releases/latest --jq .tag_name)
   binary="codex-${arch}-unknown-linux-musl"
   gh release download "$tag" -R openai/codex -D "$d" \
     -p "$binary.tar.gz" -p "$binary.sigstore"
   tar -xzf "$d/$binary.tar.gz" -C "$d"
   cosign verify-blob --bundle "$d/$binary.sigstore" \
     --certificate-identity "https://github.com/openai/codex/.github/workflows/rust-release.yml@refs/tags/$tag" \
     --certificate-oidc-issuer https://token.actions.githubusercontent.com \
     "$d/$binary"
   mkdir -p "$HOME/.local/bin"
   install -m 755 "$d/$binary" "$HOME/.local/bin/codex")
Rerun the same commands to update Codex.

FreeBSD (official packages):
  sudo pkg install misc/codex node

macOS (Homebrew):
  brew install node
  brew install --cask codex

After installation, sign in yourself on each host:
  codex login
On a headless host:
  codex login --device-auth

Then start a new Claude Code session and run /codex:setup.
Use /codex:review for reviews and /codex:rescue <task> for delegation.
EOF
}

[ "$#" -le 1 ] || { usage >&2; exit 2; }
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  '') ;;
  *) usage >&2; exit 2 ;;
esac

need_cmd codex
need_cmd node
node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 18 || (major === 18 && minor >= 18) ? 0 : 1)' \
  >/dev/null 2>&1 || die 'Node.js 18.18+ required. Install steps: sh ~/.claude/scripts/codex-check.sh --help'
log 'Codex CLI and Node.js found. Run codex login if not signed in, then /codex:setup in Claude Code.'
