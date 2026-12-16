---
name: lean
description: Walks every file in the current project, works out how the project runs today, and proposes deleting whatever is no longer needed or true. Covers orphaned scripts, configs, workflows and assets; dead code inside live files (unused functions, variables, flags, branches); unused dependencies, CI steps, settings keys, and env vars; inside text files (CLAUDE.md, README, TODO, plans, specs) and the project's auto-memory every claim that is stale, finished, duplicated, history git already holds, or written as edit narration ("Robert changed the date to X") instead of the settled wording; and outside the tree merged branches, stale worktrees, ignored junk on disk, unused GitHub secrets. `/lean deep` also finds in history and old sessions which approach won and cuts the abandoned one, even where code still calls it. Use when the user says "/lean", "/lean deep", "clean up this repo", "remove outdated stuff", "what here is not needed anymore", "remove dead code", "the md files are full of old junk", or "prune memory".
argument-hint: "[deep] [path,...]"
---

# lean

## Purpose

Projects accumulate weight. Scripts that nothing calls anymore, a function whose last caller was removed, a workflow for a feature that is gone, configs for a linter that was replaced, a dependency nothing imports, plans for work that shipped, TODO items long done, CLAUDE.md sections about things that no longer exist, memory entries the code has since contradicted, branches merged months ago. Each stale file and dead function costs attention, and each stale line in an always-loaded file costs context in every session and teaches the next one something false.

lean reads every file, builds an end-to-end picture of how the project actually runs today, and proposes deleting what that picture does not need. It only removes, with two exceptions: edit narration gets rewritten to the settled wording it describes, and in deep mode callers of an abandoned path move to the one that replaced it.

## When NOT to use

- Capturing new knowledge from a session. Use `calibrate`.
- Saying the same in fewer words. Use `compress`, after lean.
- Code that is used but wrong, duplicated, or badly shaped. Use `ica`; lean names what it met in the tail line and leaves it.

## Scope

- **Mode:** `/lean` finds what nothing needs. `/lean deep` adds what the project still runs but the user has already decided against, and reads the repo with parallel agents (step 2, Deep). A path named `deep` is written `./deep`.
- **Target:** the paths given as arguments, else the git root of cwd.
- **In scope:** every tracked file, untracked files not ignored by `.gitignore`, this project's auto-memory directory when the session has one (the one named in the system prompt, with its `MEMORY.md` index), and the repo's state outside the tree (step 2, layer 5). Skip vendored and generated trees (`node_modules`, `vendor`, build output) and read lockfiles only to check they match a manifest.
- **Out of scope:** Claude Code's own ephemera under `~/.claude` and its temp dirs (`/prune` clears those), the workspace `~/dev/CLAUDE.md` and other nadrbomz-deployed copies (change those only from their source in `~/dev/nadrbomz`, and only on explicit request), and anything outside the target.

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

## Workflow

### 1. Map how the project runs today

When `ica` already built its model of this repo in this session and `git status` shows nothing changed since, reuse it. Otherwise list every file (`git ls-files` plus `git ls-files --others --exclude-standard`), then read enough to know what each one is for. Build the map from the entry points outward:

- **Entry points:** what a user, CI, or deploy actually runs. Main binaries and packages, scripts named in README usage, Makefile or justfile targets, `package.json` scripts, workflow triggers and the steps they call, deploy or install lists, cron and service units.
- **Reachability:** follow each entry point to what it uses: imports, `source`d files, script calls, files copied or deployed, templates, fixtures loaded by tests, assets referenced by docs or code. Inside each reached file, follow on to the functions, branches, flags, and config keys the entry points can actually reach.
- **Conventional files:** some files are needed without being referenced, because a tool or a human reads them by name: `LICENSE`, `README`, `.gitignore`, `CLAUDE.md`, a linter config whose linter still runs, `.github/` templates.

Also read `git log --since='6 months ago' --format='%cs %s' --name-status` to see what is alive and what was recently replaced. Every later verdict is measured against this map, not against what the docs claim.

### 2. Judge, layer by layer

Every candidate is proven, not assumed: grep the whole repo for its name and path (CI, docs, and scripts included), check whether a tool still reads it, and find the commit that replaced or orphaned it (`git log -S'<name>'`).

**Layer 1: whole files.** A file is a candidate when it is neither reachable from an entry point nor a conventional file whose reader still exists.

| Signal | Typical case |
|---|---|
| Orphan | a script, module, asset, test, or fixture nothing references and no entry point reaches |
| Dead tool config | config for a linter, formatter, CI service, or bot the project no longer uses |
| Dead workflow | a CI job for a removed feature, target, or platform |
| Superseded | an old version kept beside its replacement (`foo.sh` and `foo2.sh`, `old/`, `*.orig`) |
| Committed output | a generated file the build recreates anyway (unless the repo ships it on purpose, as a banner or a release artifact) |
| Leftover | `*.bak` (including `HANDOFF.md.bak`), scratch notes, empty files, debug dumps; a live `HANDOFF.md` is an in-flight bridge, not a leftover |

**Layer 2: dead code inside live files.**

| Signal | Typical case |
|---|---|
| Unused name | a function, export, variable, parameter, constant, or import nothing reads |
| Unreachable | a branch whose condition can no longer be true, code after an unconditional exit, a case for a value nothing produces |
| Dead switch | a flag, option, or env var nothing sets, or one whose other side is never taken |
| Expired compatibility | a workaround or branch for a platform, tool version, or data format the project no longer supports; check it against the baseline the project states, not against what is modern |
| Commented-out code | code kept in a comment; git holds the old version |
| Stale comment | a comment describing code that is gone or now does something else; a TODO whose work is done or dropped |
| Debug residue | leftover trace output, a hardcoded test value, a disabled check |

Use the stack's own dead-code tool when it is already installed (`shellcheck` for unused and unreachable shell, `staticcheck` or `deadcode` for Go, `knip` for JS and TS, `vulture` for Python, compiler warnings); never install one. A tool hit is a lead: confirm each with grep, and look for use the tool cannot see: names built from strings, `eval`, reflection, a file a deploy list copies by name, a function a user calls from an interactive shell. A library's exported names may have callers outside the repo: keep them unless the project says they are internal.

**Layer 3: dependencies and config.**

| Signal | Typical case |
|---|---|
| Unused dependency | a package in the manifest nothing imports, a tool pinned or installed in CI that no step runs |
| Dead CI part | a step, matrix entry, cache, secret reference, env var, or permission no later step needs |
| Unread setting | a config key, env var, or CLI flag that is documented or set and that no code reads |
| Stale allowance | a permission, allowlist entry, or ignore rule for a tool or path the project no longer has |
| Stale pattern | a `.gitignore` or `.gitattributes` line for something the project can no longer produce; a block mirrored from another source (the `gitignore_zero` body) stays as its source has it |

**Layer 4: text files and memory,** section by section and entry by entry, because a needed file can still hold stale content.

| Signal | How to prove it |
|---|---|
| Points at something gone | the path, function, flag, command, env var, or URL no longer exists |
| Work that is finished | a plan, spec, or TODO item whose result is in the code; cite the commit (`git log -S'<symbol>'`) |
| History git already holds | chronologies, "Done" or "Decisions" sections, "we switched X to Y on <date>" |
| Duplicate | the same fact lives in a more canonical file; keep that one, cite it |
| Derivable | layouts, stack lists, or signatures any session can read from the code |
| Contradicted | the text says X, the code does Y |
| Expired | a dated deadline, a workaround whose cause is fixed, a "for now" that ended |
| Edit narration | the text tells who changed what instead of stating the result: "Robert moved the date to 12 March", "per user request the limit is now 5", "updated: X instead of Y", "user wants it this way"; the fix is the final wording alone ("Date: 12 March", "Limit: 5"), keeping a rationale only when it explains a constraint the code cannot |

**Layer 5: outside the tree.** Read-only queries; nothing here is in a commit, so every deletion is permanent or outward-facing.

| Signal | How to find it |
|---|---|
| Merged local branch | `git branch --merged <default>`, minus the default and the current branch |
| Merged remote branch | `git fetch --prune`, then `git branch -r --merged origin/<default>` |
| Stale worktree | `git worktree list` showing a path that is gone or a branch already merged |
| Old stash | `git stash list` with dates; list only, the user knows what is in them |
| Ignored junk on disk | `git clean -ndX` (a dry run): build output, caches, logs, backups, grouped by directory with its size. Never propose `.env*`, keys, credentials, `*.local.*` settings, or editor state |
| Unused GitHub secret or variable | `gh secret list` and `gh variable list` against the names the workflows reference |

**Cascade.** Assume every candidate so far is gone, then judge again: the helper only the deleted script called, the dependency only that helper imported, the CI step that installed it, the README section that described it, the ignore rule for its output. Repeat until a pass adds nothing. Candidates that only make sense together become one item.

**Keep, even if old:** gotchas and failure contracts, rationale the code cannot explain, safety prohibitions, open work, pointers that still resolve, and anything you could not disprove. Doubt means keep; a three-year-old file that is still used stays. Think through what breaks if it disappears: a deploy step, a CI job, a user following the README, another host, a platform the project still supports. If something would break, it is needed; the one exception is an abandoned path whose callers move in the same item.

**Deep: abandoned paths** (`/lean deep` only). An abandoned path is a way of doing something that a later decision replaced while code still reaches it: the old fallback, the losing variant, the switch between the two. Reachability cannot find it, only the decision can.

1. **Split the reading.** Give each agent one part of the repo (at most four), and one more agent the history. Agents only read and report. A part's agent returns what the part does, what it calls outside itself, its candidates from layers 1 to 4 with evidence, and every place where two ways of doing one thing live side by side. It greps the whole repo before calling anything unused. Without delegation, do the same reading directly.
2. **Recover the decisions.** The history agent reads `git log`, pull requests and issues with their comments, `TODO`, plans and `HANDOFF.md`, project memory, then old sessions the way the "Old sessions" section of `~/.claude/skills/synthesis/SKILL.md` describes. Add what this conversation settled. For each subject, record the final state, what it replaced, the date, and the source. The latest decision wins. Only the user's own words or a merged change count as a decision; an assistant's suggestion, an open question, or an experiment does not.
3. **Compare with the code.** For each decision, find what still carries the replaced way: branches, helpers, flags, env vars, config, tests, fixtures, dependencies, CI steps, docs. If the code never got the final path, that is unfinished work: name it in the tail line, propose no cut.
4. **Prove the cut.** List every caller of the abandoned path and what each needs from it: inputs, outputs, exit codes, platforms, existing data. The final path must cover all of it. If one caller needs something it lacks, keep the path and name that need in the tail line. A fallback that still catches a real failure, or a path the project's stated baseline needs, is not abandoned.
5. **Propose the whole cut as one item:** which callers move to the final path, and everything that then goes, found by the cascade above.

Check every agent's candidate yourself in the live code before it enters the menu. Quote a session by date and only as much as proves the decision, never a secret that appears in it.

### 3. Present

Groups in layer order; within each, biggest win first; empty groups omitted. Many small hits in one file (ten unused variables) are one item. Always-loaded files (CLAUDE.md, `MEMORY.md`) get an est. token saving (chars / 4).

```markdown
## lean: <project>

<one or two lines: what the project is today, how much no longer serves it>

### Files
1. `<path>` (<signal>): <evidence: no references, replaced by `<path>` in <hash>, tool removed in <hash>>

### Dead code
2. `<file>:<line>` `<name>` (<signal>): <evidence>

### Abandoned paths
3. <old way> -> <final way>: decided <date> in <commit, PR, file, or session>
   Now: <what still reaches the old way, as `<file>:<line>`>
   Change: <callers that move>; delete <functions, flags, tests, docs, dependencies>
   Why: <how the final way covers what each caller needs>

### Dependencies and config
4. `<file>` `<key or name>` (<signal>): <evidence>

### Stale content
5. `<file>` > "<section, quoted short>" (<signal>): <evidence> (est. <N> tokens/session if always loaded)
   For edit narration, show the rewrite: "<current>" -> "<settled wording>"

### Memory
6. `<memory-file>.md`: "<its one-line content>" (<signal>): <evidence>

### Outside the tree
7. <branch, worktree, directory with size, or secret> (<signal>): <evidence>

**Kept despite age:** <one line naming what looked old but is still used or true, and anything used but wrong that belongs to `ica`; in deep mode also unfinished moves to a decided path and the oldest session read>
```

Memory, untracked files, ignored files, and stashes are not in git, so a deletion there is permanent: the menu's quote is the user's only record.

### 4. Apply the picks

- Delete the picked files, code, and sections, and replace picked edit narration with its settled wording. Remove a deleted memory's line from `MEMORY.md` and fix any `[[link]]` that pointed at it.
- For a picked abandoned path, move the callers first and run the checks, then delete the old path and run them again. Both land in one commit that names the decision, without quoting a session. If a check fails because the final path lacks something, restore the old one and report the item as not applied.
- Sweep the project for references to everything deleted (paths, names, section titles) and fix them in the same commit (workspace CLAUDE.md #11). A file listed in a deploy list, CI step, or README must leave all of them together.
- Judge the touched files once more: a deletion leaves its own orphans (an import, a helper, a variable). Remove those in the same commit.
- Verify nothing still needed broke: run the project's build, tests, linters, or `sh -n` on touched scripts, whatever exists, and walk each entry point from the map to confirm everything it reaches is still there.
- Outside the tree: delete a local branch with `git branch -d` (it refuses an unmerged one) and put its tip hash in the report so it can be restored. Remote branches and GitHub secrets wait for the separate go.
- One commit per group; each abandoned path gets its own.

The report adds the est. tokens saved per session in always-loaded files.
