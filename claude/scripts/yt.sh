#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Print a YouTube video's metadata and English transcript as plain text for an LLM to read.
set -eu

log()  { printf '%s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. $2"; }

usage() {
  cat <<'EOF'
Usage: yt.sh <youtube-url> | install | remove

<youtube-url>  Print title, channel, duration, upload date, description, and the
               English transcript (manual captions, else auto) with a [hh:mm:ss]
               marker each minute. Uses ~/.config/yt/cookies.txt or $YT_COOKIES.
install        Debian 13 x86_64 only: install yt-dlp (GPG-signed checksums) and
               deno (release checksum) into ~/.local/bin. Uses sudo only to apt
               install curl, gpg or unzip when missing. Rerun to update.
remove         Delete yt-dlp and deno from ~/.local/bin.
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

install_tools() {
  need_debian13
  apt_missing curl:curl gpg:gpg unzip:unzip
  d="$(mktemp -d)"
  trap 'rm -rf "${d}"' EXIT
  trap 'exit 1' HUP INT TERM
  cd "${d}"
  rel=https://github.com/yt-dlp/yt-dlp/releases/latest/download
  for f in yt-dlp_linux SHA2-256SUMS SHA2-256SUMS.sig; do curl -fsSLO "${rel}/${f}"; done
  mkdir -m 700 gnupg
  curl -fsSL https://github.com/yt-dlp/yt-dlp/raw/master/public.key | gpg -q --homedir gnupg --import
  gpg -q --homedir gnupg --verify SHA2-256SUMS.sig SHA2-256SUMS
  sha256sum -c --ignore-missing SHA2-256SUMS
  z=deno-x86_64-unknown-linux-gnu.zip
  rel=https://github.com/denoland/deno/releases/latest/download
  curl -fsSLO "${rel}/${z}"
  curl -fsSLO "${rel}/${z}.sha256sum"
  sha256sum -c "${z}.sha256sum"
  unzip -q "${z}" deno
  mkdir -p "${HOME}/.local/bin"
  install -m 755 yt-dlp_linux "${HOME}/.local/bin/yt-dlp"
  install -m 755 deno "${HOME}/.local/bin/deno"
  log "installed yt-dlp $("${HOME}/.local/bin/yt-dlp" --version), $("${HOME}/.local/bin/deno" --version | head -n 1)"
}

remove_tools() {
  rm -f "${HOME}/.local/bin/yt-dlp" "${HOME}/.local/bin/deno"
  log "removed yt-dlp and deno"
}

[ "$#" -le 1 ] || { usage >&2; exit 2; }
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  install) install_tools; exit 0 ;;
  remove) remove_tools; exit 0 ;;
  '') usage >&2; exit 2 ;;
esac
url="$1"

need_cmd yt-dlp "Install: sh ~/.claude/scripts/yt.sh install (Debian 13)"
need_cmd deno "yt-dlp needs it for YouTube. Install: sh ~/.claude/scripts/yt.sh install (Debian 13)"

cookies="${YT_COOKIES:-${HOME}/.config/yt/cookies.txt}"
set --
if [ -f "${cookies}" ]; then
  if [ ! -r "${cookies}" ] || [ ! -w "${cookies}" ]; then die "cookies file not readable and writable: ${cookies}"; fi
  set -- --cookies "${cookies}"
elif [ -n "${YT_COOKIES:-}" ]; then
  die "YT_COOKIES file not found: ${YT_COOKIES}"
fi

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
trap 'exit 1' HUP INT TERM

# --print implies --simulate, which skips writing subtitles; --no-simulate restores it.
yt-dlp --no-warnings --no-simulate --skip-download --no-playlist \
  --print '# %(title)s' \
  --print 'channel: %(channel)s' \
  --print 'duration: %(duration_string)s' \
  --print 'uploaded: %(upload_date>%Y-%m-%d)s' \
  --print 'url: %(webpage_url)s' \
  --print-to-file '%(description)s' "${work}/description.txt" \
  --write-subs --sub-langs 'en.*' --sub-format vtt \
  -o "${work}/sub.%(ext)s" \
  "$@" "${url}" </dev/null || die "yt-dlp failed for ${url}"

# Without manual captions, take only en-orig: YouTube's auto "en" track is served
# through its translation endpoint, which answers HTTP 429 (yt-dlp issue 13831).
if ! ls "${work}"/sub.en*.vtt >/dev/null 2>&1; then
  yt-dlp --no-warnings --skip-download --no-playlist \
    --write-auto-subs --sub-langs 'en-orig' --sub-format vtt \
    -o "${work}/sub.%(ext)s" \
    "$@" "${url}" </dev/null || die "yt-dlp failed to fetch auto captions for ${url}"
fi

if [ -s "${work}/description.txt" ]; then
  log ''
  log '## description'
  cat "${work}/description.txt"
fi

sub=""
for f in "${work}/sub.en.vtt" "${work}/sub.en-orig.vtt" "${work}"/sub.en-*.vtt; do
  [ -f "${f}" ] && { sub="${f}"; break; }
done
[ -n "${sub}" ] || die "no English captions for ${url}; transcribe the audio instead"

log ''
log "## transcript ($(basename "${sub}" .vtt | sed 's/^sub\.//'))"
# Auto-captions repeat each line across rolling cues, so print only unseen lines.
awk '
  / --> / {
    split($1, t, ":"); m = (length(t) == 3) ? t[1] * 60 + t[2] : t[1]
    if (m != last) { printf "\n[%s]\n", (length(t) == 3) ? t[1] ":" t[2] ":" substr(t[3], 1, 2) : "00:" t[1] ":" substr(t[2], 1, 2); last = m }
    cue = 1; next
  }
  /^$/ { cue = 0; next }
  cue {
    gsub(/<[^>]*>/, ""); gsub(/&amp;/, "\\&"); gsub(/&gt;/, ">"); gsub(/&lt;/, "<"); gsub(/&nbsp;/, " ")
    sub(/^[ \t]+/, ""); sub(/[ \t]+$/, "")
    if ($0 != "" && !seen[$0]++) print
  }
' last=-1 "${sub}"
