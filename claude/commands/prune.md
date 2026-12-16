---
description: Preview Claude Code cleanup. Explicit --apply deletes inactive data and keeps live sessions, credentials, configuration, tooling and memory for projects in ~/dev.
argument-hint: "[--dry-run | --apply]"
disable-model-invocation: true
allowed-tools: Bash(~/.claude/scripts/prune.sh:*)
---

Only on explicit invocation. No argument or `--dry-run` previews. Only the exact argument `--apply` authorizes permanent deletion. Reject all other arguments and never pass free text to the shell.

Run `~/.claude/scripts/prune.sh --dry-run` or `~/.claude/scripts/prune.sh --apply` accordingly. Report the result, including any skipped or failed targets, in the user's language. Never inspect conversations or remove files outside the script.
