---
name: lean
description: Walks every file in the current project, works out how the project runs today, and proposes deleting whatever is no longer needed or true. Covers orphaned scripts, configs, workflows and assets; dead code inside live files (unused functions, variables, flags, branches); unused dependencies, CI steps, settings keys, and env vars; inside text files (CLAUDE.md, README, TODO, plans, specs) and the project's auto-memory every claim that is stale, finished, duplicated, history git already holds, or written as edit narration ("Robert changed the date to X") instead of the settled wording; and outside the tree merged branches, stale worktrees, ignored junk on disk, unused GitHub secrets. `/lean deep` keeps what a checkout created today would contain and covers disk use, abandoned approaches and clutter sources. Use when the user says "/lean", "/lean deep", "clean up this repo", "remove outdated stuff", "what here is not needed anymore", "remove dead code", "the md files are full of old junk", or "prune memory".
argument-hint: "[deep] [path,...]"
---

# lean

## Purpose

Projects accumulate weight. Scripts that nothing calls anymore, a function whose last caller was removed, a workflow for a feature that is gone, configs for a linter that was replaced, a dependency nothing imports, plans for work that shipped, TODO items long done, CLAUDE.md sections about things that no longer exist, memory entries the code has since contradicted, branches merged months ago. Each stale file and dead function costs attention, and each stale line in an always-loaded file costs context in every session and teaches the next one something false.

lean reads every file, builds an end-to-end picture of how the project actually runs today, and proposes deleting what that picture does not need. It only removes, with two exceptions: edit narration gets rewritten to the settled wording it describes, and in deep mode callers of an abandoned path move to the one that replaced it and a writer that keeps producing clutter gets fixed.

## When NOT to use

- Capturing new knowledge from a session. Use `calibrate`.
- Saying the same in fewer words. Use `compress`, after lean.
- Code that is used but wrong, duplicated, or badly shaped. Use `ica`; lean names what it met in the tail line and leaves it.

## Scope

- **Mode:** `/lean` finds what nothing needs. `/lean deep` asks whether the project would create each thing today, adds what it still runs but the user has already decided against, and reads the repo with parallel agents (step 2, Deep). A path named `deep` is written `./deep`.
- **Target:** the paths given as arguments, else the git root of cwd.
- **In scope:** every tracked file, untracked files not ignored by `.gitignore`, this project's auto-memory directory when the session has one (the one named in the system prompt, with its `MEMORY.md` index), and the repo's state outside the tree (step 2, layer 5). Skip line-by-line review of vendored and generated trees. Include their disk use in deep mode. Read lockfiles only to check they match a manifest.
- **Out of scope:** client session data and temporary files outside the target, the workspace `~/dev/CLAUDE.md` and other nadrbomz-deployed copies (change those only from their source in `~/dev/nadrbomz`, and only on explicit request), and anything outside the target.

## Output

Follow the [shared menu rules](../../menu.md).

## Workflow

### 1. Map how the project runs today

Reuse an `ica` model from this conversation only after checking HEAD and the working tree. Always refresh the disk inventory in deep mode. Otherwise list every file (`git ls-files` plus `git ls-files --others --exclude-standard`), then read enough to know what each one is for. Build the map from the entry points outward:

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
| Merged remote branch | compare `git ls-remote --heads origin` with locally verified merged tips. Leave unseen commits unclassified |
| Stale worktree | `git worktree list` showing a path that is gone or a branch already merged |
| Old stash | `git stash list` with dates; list only, the user knows what is in them |
| Ignored junk on disk | `git clean -ndX` (a dry run): build output, caches, logs, backups, grouped by directory with its size. Never propose `.env*`, keys, credentials, `*.local.*` settings, or editor state |
| Unused GitHub secret or variable | `gh secret list` and `gh variable list` against the names the workflows reference |

**Disk inventory (`/lean deep`).** Walk the requested tree on disk, including hidden, ignored, untracked, empty and generated directories. Stay inside the target, skip symlink targets and treat Git metadata as managed storage. Compare disk usage with tracked paths. Check what produces each candidate, who still uses it and whether a clean build can recover it. Check open tasks, reference assets, current builds and running jobs before proposing a cut.

Separate tracked changes, reproducible caches and unique local files. Give sizes by group and a total without counting nested paths twice. Name what a rebuild costs. For local-only deletions show exactly which paths or batches would go and require an explicit pick. Recheck the list before deleting. Never expand a reviewed batch to new files. Use the owning tool for managed caches and verify remote copies before pruning LFS. Report actual space recovered separately from Git history.

**Cascade.** Assume every candidate so far is gone, then judge again: the helper only the deleted script called, the dependency only that helper imported, the CI step that installed it, the README section that described it, the ignore rule for its output. Repeat until a pass adds nothing. Candidates that only make sense together become one item.

**Keep, even if old:** gotchas and failure contracts, rationale the code cannot explain, safety prohibitions, open work, pointers that still resolve, and anything you could not disprove. Doubt means keep, except for tracked files in deep mode (step 2, Deep: today's checkout); a three-year-old file that is still used stays. Think through what breaks if it disappears: a deploy step, a CI job, a user following the README, another host, a platform the project still supports. If something would break, it is needed; the one exception is an abandoned path whose callers move in the same item.

**Deep: today's checkout** (`/lean deep` only). Before judging, work out what the repo would contain if it were created today for the current product, decisions and workflow. Judge every file and directory against that. Each needs a present purpose: a consumer whose result someone still uses, a commitment, a licence, or a unique source still needed. A valid link, a passing test or an existing generator is not a purpose by itself, since the thing pointing at it may be just as dead.

- **Doubt:** investigate until the evidence runs out. If a tracked file's purpose is still unclear, propose it with the open question stated, since git can restore it. Keep an untracked or ignored file that may be unique and name it in the tail line.
- **Recurring clutter:** for every leftover, find what wrote it. If that writer still runs, propose fixing it in the same item as the residue. Do not hide clutter behind an ignore rule, an archive directory or a new cleanup job.

**Deep: abandoned paths** (`/lean deep` only). An abandoned path is a way of doing something that a later decision replaced while code still reaches it: the old fallback, the losing variant, the switch between the two. Reachability cannot find it, only the decision can.

1. **Split the reading.** Give each agent one part of the repo (at most four), and one more agent the history. Agents only read and report. A part's agent returns what the part does, what it calls outside itself, its candidates from layers 1 to 4 with evidence, and every place where two ways of doing one thing live side by side. It greps the whole repo before calling anything unused. Without delegation, do the same reading directly.
2. **Recover the decisions.** The history agent reads `git log`, pull requests and issues with their comments, `TODO`, plans and `HANDOFF.md`, and permitted project memory. Add what this conversation settled. For each subject, record the final state, what it replaced, the date, and the source. The latest decision wins. Use the user's explicit decisions and documented project commitments. A merge shows what changed. Verify the reason before treating an earlier approach as abandoned.
3. **Compare with the code.** For each decision, find what still carries the replaced way: branches, helpers, flags, env vars, config, tests, fixtures, dependencies, CI steps, docs. If the code never got the final path, that is unfinished work: name it in the tail line, propose no cut.
4. **Prove the cut.** List every caller of the abandoned path and what each needs from it: inputs, outputs, exit codes, platforms, existing data. The final path must cover all of it. If one caller needs something it lacks, keep the path and name that need in the tail line. A fallback that still catches a real failure, or a path the project's stated baseline needs, is not abandoned.
5. **Propose the whole cut as one item:** which callers move to the final path, and everything that then goes, found by the cascade above.

Check every agent's candidate yourself in the live code before it enters the menu. Cite the deciding change or the current instruction. Keep secrets out of the report.

### 3. Present

Groups in layer order; within each, biggest win first; empty groups omitted. Many small hits in one file (ten unused variables) are one item. Always-loaded files (CLAUDE.md, `MEMORY.md`) get an est. token saving (words × 1.3, as in `compress`).

```markdown
## lean: <project>

<one or two lines: what the project is today, how much no longer serves it>

### Files
1. `<path>` (<signal>): <evidence: no references, replaced by `<path>` in <hash>, tool removed in <hash>>

### Dead code
2. `<file>:<line>` `<name>` (<signal>): <evidence>

### Abandoned paths
3. <old way> -> <final way>: decided <date> in <commit, PR, file or current request>
   Now: <what still reaches the old way, as `<file>:<line>`>
   Change: <callers that move>; delete <functions, flags, tests, docs, dependencies>
   Why: <how the final way covers what each caller needs>

### Recurring clutter
4. `<path>` (<size>): written by `<file>:<line>`
   Change: <fix to the writer>; delete <residue>

### Dependencies and config
5. `<file>` `<key or name>` (<signal>): <evidence>

### Stale content
6. `<file>` > "<section, quoted short>" (<signal>): <evidence> (est. <N> tokens/session if always loaded)
   For edit narration, show the rewrite: "<current>" -> "<settled wording>"

### Memory
7. `<memory-file>.md`: "<its one-line content>" (<signal>): <evidence>

### Outside the tree
8. <branch, worktree, directory with size, or secret> (<signal>): <evidence>

**Kept despite age:** <one line naming what looked old but is still used or true, and anything used but wrong that belongs to `ica`; in deep mode also unfinished moves to a decided path and gaps in the evidence>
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
- **Deep only:** once the picks are committed, give a fresh read-only reviewer the resulting tree, the settled decisions, the items the user skipped and the today's checkout test above, without your other findings or verdicts. Without delegation, do that pass yourself and say so. Look at the disk again after the checks, since they can leave output behind. Verify what comes back and present it as a new menu. Repeat after each applied round until a pass finds nothing to act on or the user stops. Do not offer skipped items again.

The report adds the est. tokens saved per session in always-loaded files.
