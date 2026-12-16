---
name: yt
description: Fetches a YouTube video's English transcript and metadata so the session understands what the video says, then summarizes it. Use when the user uses "/yt" with a URL, pastes a YouTube link and asks what it is about, or wants a video summarized, quoted, or questioned.
argument-hint: "<youtube-url>"
---

# yt

1. Run `sh ~/.claude/scripts/yt.sh '<url>'`. It prints the video's metadata, description, and English transcript with a `[hh:mm:ss]` marker each minute.
2. If it fails, relay its error in one line and stop. A missing tool's error names the install command; leave running it to the user.
3. On success, reply in the user's language: one line on what the video is, who speaks, and how long it runs; the main points in order with their `[hh:mm:ss]`; the speaker's claims, numbers, tools, and recommendations kept exact.
4. Keep the transcript for follow-ups and quote it verbatim when asked what was said. Auto-captions mishear names and jargon: flag a term that looks wrong instead of correcting it.
