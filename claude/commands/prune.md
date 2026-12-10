---
description: Clear Claude ephemera (transcripts, history, plans, caches, daemon/agent-view state) and whole project dirs no longer in ~/dev. Deletes by default after stopping the background daemon; --dry-run only lists targets and sizes. Preserves credentials, settings, plugins, skills, commands, agents, hooks, and memory/ of projects still in ~/dev.
argument-hint: "[--dry-run]"
disable-model-invocation: true
allowed-tools: Bash(~/.claude/scripts/prune.sh:*)
---

Run `~/.claude/scripts/prune.sh $ARGUMENTS` and relay its output verbatim: the target list with sizes on `--dry-run`, otherwise its single `cleared <size>` line. Add nothing to it.

If the script fails, relay its error in one line and stop. Do nothing else, and delete nothing the script does not handle.
