---
name: prune
description: Preview or explicitly delete inactive local Codex sessions, including archived sessions. Never run as part of another skill.
argument-hint: "[--dry-run | --apply]"
disable-model-invocation: true
---

# prune

Only on explicit invocation. No argument or `--dry-run` previews. Only the exact argument `--apply` authorizes permanent deletion. Reject all other arguments and never pass free text to the shell.

Run `sh ~/.codex/prune/prune.sh --dry-run` or `sh ~/.codex/prune/prune.sh --apply` accordingly. Report the result, including any skipped or failed sessions, in the user's language. Never read conversation contents, remove databases or retry a refusal by deleting files yourself.
