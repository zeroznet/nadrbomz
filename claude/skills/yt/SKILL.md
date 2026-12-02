---
name: yt
description: Fetches a YouTube video's English transcript and metadata so the session understands what the video says, then summarizes it. Use when the user says "/yt <url>", pastes a YouTube link and asks what it is about, or wants a video summarized, quoted, or questioned.
argument-hint: "<youtube-url>"
---

# yt

Claude cannot watch video. This skill reads it through its English captions: manual ones when the uploader provided them, YouTube's auto-generated ones otherwise.

## Steps

1. Run `sh ~/.claude/skills/yt/yt.sh '<url>'` with the URL from the arguments. It prints title, channel, duration, upload date, URL, description, then the transcript with a `[hh:mm:ss]` marker each minute.
2. If it fails, relay its error in one line and stop. When a tool is missing, also show the install steps for this OS from `sh ~/.claude/skills/yt/yt.sh --help`. Do not install, retry, or work around anything yourself.
3. On success, reply in the user's language with:
   - one line: what the video is, who speaks, how long it runs;
   - the main points in order, each with the `[hh:mm:ss]` where it starts;
   - concrete claims, numbers, tools, and recommendations the speaker makes, kept exact.
4. Keep the transcript in context for follow-up questions. Quote it when asked what was said; do not paraphrase a quote. Auto-captions mishear names and jargon: when a term looks wrong, flag it instead of silently correcting it.
