# HOWTO: which command when

One question, tweak or bug needs no command, just chat.

## Before the work

| You want to | Command |
|---|---|
| Settle a few open choices in a small task | `/align [N]` |
| Think through a new feature | `/align deep`, then plan mode (shift+tab) |
| Cited research on a topic | `/deep-research <question>` with budget, use case and region |
| Reconsider an earlier decision | `/synthesis [topic]`, or `/synthesis research [topic]` to add new research |

## Check a change

| You want to | Command |
|---|---|
| Make a heavy diff simpler (edits the code) | `/simplify [path]` |
| Get a second opinion before merge | `/code-review` |
| Check auth, crypto, permissions or SQL | `/security-review` |

## Tidy a repo

Run them in this order. Each shows a menu and changes nothing before you pick. `deep` also looks for the cause.

| You want to | Command |
|---|---|
| 1. Cut the tokens loaded into every session | `/compress [file]` |
| 2. Delete what nobody needs | `/lean`, `/lean deep` |
| 3. Make similar things look and work alike | `/consistency`, `/consistency deep` |
| 4. Fix broken or fragile processes | `/ica`, `/ica deep`. A pick gets a proposal, not an edit. |

To set a new or old repo up like my best ones, use `/uplift [path]`.

## End or hand over

| You want to | Command |
|---|---|
| Save what the session taught | `/calibrate`, or `/calibrate light` for recent messages only |
| Continue in a new session | `/handoff`, then `/handoff --apply` there |
| Continue on another host | `/handoff --print` and copy the text |
| Delete old Claude or Codex sessions | `/prune` in Claude, `$prune` in Codex. Add `apply` to delete. |

## Other

| You want to | Command |
|---|---|
| Work until a testable goal is met | `/goal all tests in test/auth pass and lint is clean` |
| Automate "when X, do Y" | `/update-config` |
| Summarize a YouTube video | `/yt <url>` |
| Design or polish a website | `/impeccable`, in Codex `$impeccable` (first `sh ~/.claude/scripts/web.sh install`) |
