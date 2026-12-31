# HOWTO: skill flows

| Situation | Command |
|---|---|
| One question, one tweak, one bug | just chat |
| Small task with a few decisions still open | `/align [N]` asks one batch of up to N questions |
| New feature, or a plan that feels thin | `/align deep`, then plan mode (shift+tab) |
| Diff feels heavy | `/simplify [path]` |
| Second opinion before merge | `/code-review` |
| Touched auth, crypto, perms, SQL | `/security-review` |
| New or old repo should match my best projects of its kind, current practice, and useful MCPs, connectors or CLIs | `/uplift [path]` |
| Repo, code, docs or memory hold dead weight | `/lean` |
| Repo should hold only what you would create today, without approaches you already decided against | `/lean deep [path]` |
| Similar things have different names, locations or conventions | `/consistency [area]` |
| Find why exceptions or leftover files keep coming back | `/consistency deep [area]` |
| Files loaded into every session cost too many tokens | `/compress [file]` (after `/lean`) |
| Repo should work right end to end: broken, fragile or tangled processes | `/ica [area]` (after `/lean`) |
| A working process keeps needing workarounds. Could a simpler design meet the original need? | `/ica deep [area]` (after `/lean deep`) |
| Reconsider a decision against prior attempts and the outcome in real use | `/synthesis [topic]` or `/synthesis research [topic]` to add independent research |
| Cited research on a topic | `/deep-research <question>` |
| Summarize or question a YouTube video | `/yt <url>` |
| Design, critique or polish a website or UI | `/impeccable [command] [target]`, `$impeccable` in Codex (after `sh ~/.claude/scripts/web.sh install`) |
| Automate "when X, do Y" | `/update-config` |
| Task with a checkable end state | `/goal <condition>` |
| Clear Claude data or saved Codex sessions | Claude `/prune` or Codex `$prune` previews its own targets. Add `--apply` to delete. |
| Session ends, or the same correction keeps coming back | `/calibrate`, or `/calibrate --light` for recent messages only |
| Continue on another host | `/handoff --print` to copy the snapshot. Locally use `/handoff` then `/handoff --apply`. |

Menu skills report recommendations and evidence before a pick. In `ica` a pick only requests a proposal. Skill handoffs keep the scope of the request. Use the current conversation and project records, including Git, without mining previous chats.

## Gotchas

- `/goal` needs a testable condition: `/goal all tests in test/auth pass and lint is clean`, not "make it nice".
- `/deep-research` wants a specific question with budget, use case and region up front.
- `/simplify` rewrites code, `/code-review` only evaluates it.
