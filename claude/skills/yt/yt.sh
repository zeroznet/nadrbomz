#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5)
# Print a YouTube video's metadata and English transcript as plain text for an LLM to read.
set -eu

log()  { printf '%s\n' "$*"; }
warn() { printf 'warn: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
has_cmd()  { command -v "$1" >/dev/null 2>&1; }
need_cmd() { has_cmd "$1" || die "$1 not found. $2"; }

usage() {
  cat <<'EOF'
Usage: yt.sh <youtube-url>

Prints title, channel, duration, upload date, description, then the English
transcript (manual captions preferred, auto-generated as fallback), with a
[hh:mm:ss] marker every minute. Passes ~/.config/yt/cookies.txt (or
$YT_COOKIES) to yt-dlp when present.

Needs yt-dlp with yt-dlp-ejs, and deno. Never install them from pip, uv or npm,
which resolve unpinned registry packages.

FreeBSD (official packages; www/yt-dlp pulls in py-yt-dlp-ejs and deno):
  sudo pkg install www/yt-dlp

Linux x86_64 (official release binaries; the yt-dlp binary bundles yt-dlp-ejs,
its checksums are GPG-signed, deno is checked against its release checksum):
  (set -e; d=$(mktemp -d); cd "$d"
   gh release download -R yt-dlp/yt-dlp -p yt-dlp_linux -p SHA2-256SUMS -p SHA2-256SUMS.sig
   curl -fsSL https://github.com/yt-dlp/yt-dlp/raw/master/public.key | gpg --import
   gpg --verify SHA2-256SUMS.sig SHA2-256SUMS; sha256sum -c --ignore-missing SHA2-256SUMS
   install -m 755 yt-dlp_linux ~/.local/bin/yt-dlp
   z=deno-x86_64-unknown-linux-gnu.zip
   gh release download -R denoland/deno -p "$z" -p "$z.sha256sum"
   grep -qi "$(sha256sum "$z" | cut -d' ' -f1)" "$z.sha256sum"
   python3 -m zipfile -e "$z" . && install -m 755 deno ~/.local/bin/deno
   cd; rm -rf "$d")
Rerun the same to update.
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  '') usage >&2; exit 2 ;;
esac
url="$1"

need_cmd yt-dlp "Install steps: sh ~/.claude/skills/yt/yt.sh --help"
need_cmd deno "yt-dlp needs it for YouTube. Install steps: sh ~/.claude/skills/yt/yt.sh --help"

cookies="${YT_COOKIES:-${HOME}/.config/yt/cookies.txt}"
set --
if [ -f "${cookies}" ]; then
  [ -r "${cookies}" ] && [ -w "${cookies}" ] || die "cookies file not readable and writable: ${cookies}"
  set -- --cookies "${cookies}"
elif [ -n "${YT_COOKIES:-}" ]; then
  die "YT_COOKIES file not found: ${YT_COOKIES}"
fi

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT HUP INT TERM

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
