---
name: yt
description: Fetches a YouTube video's English transcript and metadata so the session understands what the video says, then summarizes it. Use when the user says "/yt <url>", pastes a YouTube link and asks what it is about, or wants a video summarized, quoted, or questioned.
argument-hint: "<youtube-url>"
---

# yt

Claude cannot watch video. This skill reads the video through its English captions: manual ones when the uploader provided them, YouTube's auto-generated ones otherwise.

## Steps

1. Run `sh ~/.claude/skills/yt/yt.sh '<url>'` with the URL from the arguments. It prints title, channel, duration, upload date, URL, description, then the transcript with a `[hh:mm:ss]` marker each minute.
2. If it exits with `yt-dlp not found` or `deno not found`, stop and show the user the install steps from `sh ~/.claude/skills/yt/yt.sh --help`. Do not install anything yourself, and never suggest pip, uv, or npm for these tools: the official GitHub release binaries avoid resolving unpinned registry packages.
3. If yt-dlp fails with `Sign in to confirm you're not a bot`, YouTube is blocking this host's IP. Say so in one line: run `/yt` from a home machine, or add a cookies file as `sh ~/.claude/skills/yt/yt.sh --help` describes. Do not retry with other clients; the block is per IP.
4. If it exits with `no English captions`, say so in one line. The fallback is to download the audio (`yt-dlp -x`) and transcribe it with Whisper; offer it, do not start it.
5. On success, reply in the user's language with:
   - one line: what the video is, who speaks, how long it runs;
   - the main points in order, each with the `[hh:mm:ss]` where it starts;
   - concrete claims, numbers, tools, and recommendations the speaker makes, kept exact.
6. Keep the transcript in context for follow-up questions. Quote it when asked what was said; do not paraphrase a quote. Auto-captions mishear names and jargon: when a term looks wrong, flag it instead of silently correcting it.

## Limits

- English only. Other languages need a different `--sub-langs`.
- Only what is said. Slides, code on screen, and demos do not appear in captions.
- Members-only, private, and age-gated videos need a cookies file from an account that can watch them.
