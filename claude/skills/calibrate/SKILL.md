---
name: calibrate
description: Review a session for corrections, recurring failures, preferences, decisions and open work. Check why existing guidance fell short, propose changes in the files that own them, and apply only the user's picks. Use before ending a session or when a correction keeps recurring.
argument-hint: "[--light]"
disable-model-invocation: true
---

# calibrate

## Purpose

Sweep the session once for two kinds of changes. Route corrections, preferences and workflow problems to the instructions or tools that govern them. Route durable decisions, reasons and unfinished work to the files the next session will read. Offer one numbered menu. Write only what the user picks.

**Selection test:** imagine a fresh session opening this project tomorrow with none of this conversation. Keep a fact if, without it, that session would get something wrong, redo work, repeat a mistake, or miss a step still owed. Drop everything else, however interesting. Selective means passing this test, not hitting a count: a fact that passes is never cut to keep the menu short.

Even a short exchange can settle a standing preference or reveal a broken rule.

## When NOT to use

- You want to author decisions or architecture rationale from scratch — that's planning work, not a sweep. Routing an already-made decision to its rationale home is the state lane's job, not excluded here.
- You want to carry the exact working state of an unfinished task into the next session or onto another host. Use `handoff`.

Ending mid-task is fine: unfinished work is exactly what the state lane captures.

## Mode detection

| Invocation | Mode | Scope |
|---|---|---|
| `/calibrate` | full | whole available conversation and permitted project records |
| `/calibrate --light` | light | last ~20 turns or last 5 user messages, whichever is smaller |

Light is for when tokens are tight or the session was short and you just want the obvious wins. Full is the default and should be preferred when you have headroom.

## Signal taxonomy

Config-lane signals. Only these types are worth routing; anything else is noise. State-lane facts have their own table under State lane.

| Signal | Symptom | Likely target |
|---|---|---|
| Explicit correction | "no, do X instead", "stop doing Y" | owning instruction or project file |
| Repeated correction or breach of an existing rule | same unwanted outcome, even in different words | diagnose before routing |
| Preference statement | "I prefer X", "always do Y", "match this tone" | feedback or user memory |
| Voice / reply-style rule | "shorter replies", "stop summarizing", "don't praise" | CLAUDE.md Voice or Behavioral Guidelines |
| Tool-call noise | same permission prompt fired repeatedly | settings.json `permissions.allow` |
| Recurring automated action | "every time we deploy, do X", "before each commit, Y" | hook in settings.json (defer to `update-config`) |
| Skill misfire | invoked skill produced wrong output and user redirected | that skill's `SKILL.md` |
| Workflow desire | "make a command that does X" | new `~/.claude/commands/<name>.md` |
| Project fact (durable) | "the reason we're doing X is Y", "deadline is Z" | project memory |
| External resource pointer | "the dashboard is at Y", "tickets go to Z" | reference memory |
| User profile fact | role, expertise, knowledge gaps | user memory |

Treat the targets above as hints. Check the routing rules and project restrictions before proposing a destination.

## What calibrate must NOT propose

Filter ruthlessly. Skip if:

- The signal is momentary state that ends with the session (which file is open, a scratch path already deleted). Work that outlives the session is not momentary: an uncommitted change, a pending push, a half-finished step, or a step owed on another host is open work for the state lane.
- The target already says this and the observed behavior matches it. If the behavior broke a rule already in force, diagnose the failure below.
- The signal is a code pattern, git-history fact, or architectural shape — those are derivable by reading the repo.
- The signal is frustration alone. A concrete correction or an explicit limit counts the first time.
- The signal is praise or hedging ("you're doing great", "this is fine"). Not durable.
- The signal would write a fix recipe for a specific bug. Fixes live in commits, not memory.

## When a correction comes back

Group incidents by the outcome the user wanted and the behavior that missed it. Count distinct incidents, including earlier ones in permitted records. A quoted repeat of one incident counts once. Keep a task-specific correction local unless the user made it general.

Compare the request, the rule in force at the time, the action and the result. Find the first place the evidence shows a failure. A rule on disk alone does not establish that the assistant saw it.

- If guidance was missing or ambiguous, propose the smallest change at its source. If two instructions conflict, resolve the conflict where it starts.
- If a clear rule was available and ignored, look for a change to the failing step. Repeating the rule in memory or adding emphasis leaves the same failure possible.
- If the cause is unknown, say what evidence is missing. Keep an unresolved issue with the open work if it passes the selection test. Do not invent a diagnosis or a standing rule.

For example, if the user twice corrected a stale release number and the skill reads an old example, propose reading the release file at that step. Check against the original failure by changing the example in a disposable copy and keeping the release file fixed. If the result still follows the example, the problem remains.

## Routing rules

When a signal could plausibly land in multiple targets, prefer in this order:

1. **Skill** if it's a correction to a specific skill's instructions — the skill itself is the right home.
2. **Command** if the user described a recurring invocation they want as a slash-command.
3. **Settings hook** if it's an automated behavior ("from now on whenever X happens"). Hooks fire deterministically; memory only nudges.
4. **Settings permissions** if it's tool-call noise. The harness reads these.
5. **Project or workspace instructions** at the narrowest scope the user intended. Use the shared source when several clients must follow the same agreement.
6. **Auto-memory** only if available, permitted and eligible under its own rules. If unavailable or forbidden, use an existing permitted home in scope. If none fits, report the gap under Skipped without writing elsewhere.

A signal goes in **one** place. No mirroring — see CLAUDE.md rule #10. If calibrate is about to propose the same change in two files, pick the canonical one and reference it from the other only if a reference is needed.

Keep each change within the authorized workspace and its permitted targets. Other projects' state is off-limits unless the user explicitly named them.

### nadrbomz-managed targets

These paths are deployed copies. `nadrbomz.sh` overwrites them from GitHub on every run, so an edit made only there is lost and never reaches other hosts:

| Deployed path | Source in `~/dev/nadrbomz/` |
|---|---|
| `~/.claude/skills/<name>/` (except `synced/`) | `claude/skills/<name>/` |
| `~/.claude/commands/`, `~/.claude/scripts/` | `claude/commands/`, `claude/scripts/` |
| `~/.claude/statusline-command.sh` | `claude/statusline-command.sh` |
| `~/.claude/settings.json` | `claude/settings.json` |
| `~/dev/CLAUDE.md`, `~/dev/HOWTO.md` | `dev/CLAUDE.md`, `dev/HOWTO.md` |
| `~/.codex/config.toml` (except its `[projects.*]` tables), `~/dev/AGENTS.override.md` | `codex/config.toml`, `codex/AGENTS.override.md` |

When a target is in this table, edit the source, copy it over the deployed path so the change applies this session too, and commit in `~/dev/nadrbomz`. For `settings.json`, `update-config` writes the deployed file; apply the same change to the source, never copy the whole deployed file back (it can carry host-local drift such as a `/model` switch). If `~/dev/nadrbomz` is missing on this host, say so in the report instead of editing only the copy.

## Output

This block is the same in every menu skill (`calibrate`, `compress`, `ica`, `lean`, `uplift`); change them together.

- Work silently. No progress notes and no findings before the menu; the menu is the first thing printed.
- Write in the user's language. Paths, commands, code, and quoted text stay exact.
- One menu: `## <skill>: <target>`, one or two lines of summary, then items numbered straight through across all groups. An item is one line when one line carries it; otherwise a title line plus `Now:`, `Change:`, `Why:` lines. Plain sentences, no analysis vocabulary, no scores.
- Every item cites its evidence: a path, a commit, or a dated source. No evidence, no item.
- Nothing found: say so in one line and stop.
- Collect the pick with the client's multiple-choice question tool (AskUserQuestion in Claude Code, request_user_input in Codex; multiSelect where the tool has it, grouped as the menu is, at most 4 options per question; a group with one item gets an apply and a skip option): label is the number plus the short title, description is the one-line change. Without the tool, end the menu with `Pick by number.`
- Nothing is written before the pick. `calibrate`, `compress`, `lean`, and `uplift` then apply the picked items and only those; `ica` works each picked item out as a proposal and changes nothing until the user says go.
- Changes outside the target repo (GitHub settings, host installs, remote branches) need a separate go with the exact commands shown.
- A skill that applies commits per the target's conventions and never pushes. Its report is one line per applied item ending in its path or commit hash, then one line naming what stayed unverified.

## State lane

The state lane extracts durable session facts and routes each into its canonical home, so the next session resumes from the project files alone.

**Sources:** the scoped conversation, relevant project records you may read, and the live state of every repo the session touched: `git status --short` (uncommitted work) and `git log --oneline @{u}..HEAD` (unpushed commits). Look in the conversation for the things that fall through cracks: steps the user still owes on another host, claims left unverified, questions asked but not answered, decisions deferred ("later", "after X").

**Reconcile first.** Before proposing anything new, check every decision, agreement, and answer the session reached against the project's files:

- Missing from the files: route it. Files say otherwise: rewrite the stale text in place.
- Read the task file whole, line by line, not only for gaps. An open line the session closed or changed gets deleted or rewritten.
- Match each short answer to the question actually asked at that point, even when numbers repeat. A quoted recommendation is not the user's decision. Apply later corrections and withdrawals. Leave an ambiguous answer open.
- Check the original goal, active limits, rejected alternatives and outstanding assistant promises. Keep scope and reasons when they affect future choices. An expired permission never becomes a standing preference.
- Verify reported writes in the file, commits in Git and pushes against the remote ref when available. Mark unverifiable claims as such. A false claim becomes a menu item.

**Fact routing table:**

| Fact kind | Destination |
|---|---|
| Open work, next steps, watch items, pending pushes, steps owed on other hosts, open questions, unverified claims | the task file or equivalent, subject to the routing rules above |
| Operational facts: setup steps, cron tables, env vars | the runbook/doc owning that topic |
| Behavior/structure changes that make the playbook stale | CLAUDE.md |
| Constraint tied to one script/module | that file's usage()/comment, or its owning doc |
| User preferences, corrections, cross-project lessons, external URLs | follow the routing rules above |
| Decisions + rationale | the project's rationale home (lessons log, commit message) |
| Already documented at destination | skip — verify it's current, don't duplicate |
| Derivable from repo/git, chronology | drop |

**Rules:** read the project's canonical files first (CLAUDE.md, TODO.md, README, owning docs, memory index) — the project's own rules win over the table; one owner per fact; rewrite in the destination's voice; update stale copies in place, never duplicate.

**Accountability gate:** every extracted fact ends in exactly one bucket — **routed** (path), **already documented** (path), **removed** (path), or **dropped** (reason). Removed covers task-file lines deleted because the session closed them. State-lane items the user declined at pick time count as dropped with reason "user skipped". No fifth bucket; loop until the list is empty. The applied report includes this routing table.

## Workflow

### 1. Scope the scan

Take the scope from the mode table. Identify applicable project and workspace rules and permitted sources. If earlier context is missing, state the gap in the summary, even when nothing was found. Report only recurrence you can substantiate.

### 2. Extract signals

Walk the scoped turns and the git state from the state-lane sources. For each config-lane signal:

- Quote the user verbatim (1 short line, paraphrase only if quote would be too long).
- Tag with one signal type from the taxonomy above.
- Check for recurrence and for an existing rule that failed. Use the diagnosis above where either applies.
- Drop anything that fails the "must not propose" filter.

For each state-lane fact, apply the selection test. Write the fact so it stands alone tomorrow: concrete paths, commit hashes, hosts, and commands, never "as discussed" or "the thing above".

### 3. Route + verify

For each surviving signal:

- Choose the target file using the routing rules, resolving nadrbomz-managed targets to their source.
- **Read the target file first.** No proposal touches a file you have not opened this session. This catches duplicates and ensures the diff fits the existing structure.
- Draft the change as a unified diff (for edits) or a complete new file body (for new memory entries / commands).
- For settings.json edits, hand off to the `update-config` skill — do not author hook/permission JSON directly inside calibrate. It knows the schema and won't break the file.

### 4. Present the sweep

State-lane items join the same numbered list as config-lane items. There is one sweep, one numbered list, one pick — not a separate list per lane.

For a repeated failure, give the observed cause or mark it unknown. Name the change that would address it. One line per item: **bold what** gets saved, plain-words why, and where it lands. No verbatim quotes, no turn numbers, no occurrence counts, no diff fences, no file bodies — the drafted change from step 3 stays in your head until apply. If the user wants to see the exact text of an item before picking, show that one item on request.

Group items by theme — never mix unrelated kinds in one flat list. Typical themes: how to communicate (voice, formatting, question style), how to work (models, process, tooling), project state (TODO, docs, facts). Related signals within a theme that share one home merge into one item rather than fragmenting the menu.

```markdown
## calibrate: <project>

<one line: how much the session left worth keeping>

### <Theme>
1. **<short title>** (`<file>`): <one plain sentence: what gets remembered or updated, and why>

### <Theme>
2. ...

**Skipped:** <one line naming the dropped signals, so the user can override>
```

Free-text "Other" in the pick covers previews and edits.

Hard rules for this step:
- List every item that passes the selection test. Put repeated failures first. Group only changes the user could reasonably approve together. A client limit on options per question splits the choices into groups without dropping any.
- Every proposal names its destination file (short path is fine; keep the absolute path for apply time).
- The one-line summary must say the substance ("save: subagents run on sonnet, haiku for trivia"), not a label ("save a model preference").

### 5. Apply

Never write before the user picks, even on `--light`. After the pick:

- Apply only the selected items, in the order listed.
- For new memory files: also update the memory `MEMORY.md` index per the auto-memory format. One index line per file.
- For skill edits: preserve frontmatter, do not bump version metadata.
- For CLAUDE.md: surgical edit, match existing style, no commentary added.
- Commit in each touched repo, `~/dev/nadrbomz` included for managed targets.

For a selected remedy, check the original failing case against the change where safe and permitted. Use a disposable example if the real action would have side effects. If only the file changed and behavior has not been tested, name that gap in the unverified line.

After the applied items, the report adds three state-lane lines that complete the accountability gate (every extracted fact ends routed, already documented, removed, or dropped). Omit a line whose bucket is empty:

```markdown
Already documented: <path> (<fact>), ...
Removed: <path> (<line>), ...
Dropped: <fact> (<reason>), ...
```

### 6. Stop

Do not summarize the session itself. Do not propose follow-up work. Calibrate's job ends when the diff lands.
