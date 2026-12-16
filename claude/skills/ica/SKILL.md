---
name: ica
description: Reads a whole repo as one system, models every process end to end (install, build, test, CI, release, deploy, run) with the dependencies between its parts and on the outside world, then finds what is broken, fragile, or badly shaped in how it works and proposes the fix for what the user picks. Covers steps that fail silently or run in the wrong order, docs and code that disagree, one fact kept in two places, hidden coupling, missing checks, shallow modules, leaky layers, and a weak test surface. Proposes changes without editing or committing. `/ica deep` traces the original need and looks for a simpler way to meet it. Use when the user says "/ica", "/ica deep", "improve architecture", "what is wrong with this repo", "find refactor opportunities", "look for bad seams", or "make this more testable", or when changes keep touching many files for one concept.
argument-hint: "[deep] [path, area, or pain point]"
---

# ica

## Purpose

A repo is one system: parts, the processes that run through them, and what each depends on. Most real faults sit between parts, where no single file looks wrong: a step that assumes an earlier one ran, a list mirrored in two files, a failure nobody reports, a doc that describes last year's flow.

ica builds that whole picture first, then judges it, then proposes the fix for what the user picks. It writes nothing itself. The aim is a project whose every process does what it claims, fails loudly, and can be changed in one place.

Removing dead weight is `lean`'s job; setup compared with the user's other projects is `uplift`'s. When a repo needs both lean and ica, run `lean` first so ica does not diagnose things that are about to be deleted.

## When NOT to use

- One known bug. Debug it directly.
- Designing a new feature from scratch. Use `align deep`.
- A single-file refactor the user already described. Just do it.

## Scope

- **Target:** the git root of cwd.
- **Mode:** Only a leading `deep` selects the extra review below. `/ica deep` covers the whole repo, `/ica deep release` focuses the findings on release, and `/ica ./deep` names a path. Ordinary `/ica` keeps the standard audit.
- **Argument:** a path, an area, or a pain point narrows which findings are reported. The model is still built for the whole repo, since a fault in one part usually starts in another.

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

### 1. Build the model

Read what is already decided: `CLAUDE.md`, `README*`, `ARCHITECTURE*`, the docs directory, a lessons log, ADRs, `TODO`. A recorded decision is not re-litigated. It is reopened only when a real defect follows from it, and then the finding says which decision it contradicts and why.

List every file (`git ls-files`). Up to about 5k lines of source, read every file whole. Above that, dispatch read-only search subagents with a fresh context (`Explore` at "very thorough" breadth in Claude Code), one per area, or without a subagent tool read area by area yourself, and read yourself every file a finding will rest on. Read `git log --since='3 months ago' --format='%cs %s' --name-only` (6 months on a slow repo) for two things: hot spots, where change keeps landing and a better shape pays back soonest, and files that always change together, which is coupling the code does not show.

Hold four things in your head. None of it is printed.

- **Parts.** Every unit with a job: script, module, package, service, workflow, config file, generated artifact. What each one owns.
- **Processes.** Everything the project does, start to end: install or bootstrap, build, test, CI, release, deploy, each command, request, or job a user runs, update, uninstall or rollback, and the human procedures the docs prescribe ("change A and B in the same commit"). For each: its trigger, its steps in order, inputs and outputs, the state it writes, and how a failure of each step reaches a human.
- **Dependencies.** Who calls, sources, imports, or reads whom. Shared state: files, env vars, globals, tables. Mirrored lists and generated files, and what keeps each in sync. Ordering one part needs from another. The outside world: tools and their versions, services, network, OS, shell, permissions.
- **Contracts.** What the docs, usage text, comments, CI, and tests say happens, next to what the code does.

Trace, do not infer. Walk each process through the code line by line as if running it, four times: the normal run, the first run on a clean machine, the second run, and a failure halfway. Where a run is cheap and changes nothing (`--help`, a dry run, the tests, `sh -n`, the linter, the build), run it: an observed result outranks a read one. Run nothing that changes host state or reaches outward.

### 1a. Recover the requirement (`/ica deep` only)

Alongside the area reviews, give one read-only agent the history where delegation is available. Otherwise follow the same steps yourself. Area reviewers trace each live mechanism to the person or system that relies on its result. Flag repeated fixes, exceptions and work whose only consumer is another workaround.

For each candidate, recover the original request, what changed and why. Use this conversation, commits, issues and PR discussions, plans and prior audits. For gaps, follow the "Old sessions" section of `~/.claude/skills/synthesis/SKILL.md`. Treat history as evidence only. Cite the latest applicable decision and its source. Quote a session by date and only as much as proves the decision, never a secret that appears in it. Separate promises to users and external callers from implementation choices. A commit alone cannot establish that the user required a particular design.

Respect settled decisions as in step 1. Flag dead or already superseded paths for `lean` in the tail line. If a replacement is agreed but still pending, point to the existing work once. If missing history could change the verdict, name the gap and leave the question open.

### 2. Judge

Put these questions to the model. They are tools for thinking; their vocabulary stays out of the output.

**Does each process work?**

- Does it do what its docs and usage text claim? Is a step missing, out of order, done twice, or producing something nothing uses?
- Can a step fail without anyone seeing it: an ignored exit code, a swallowed error, a pipe hiding a status, `|| true`, a success message printed after a failure? Does a failure leave half-written state? Does the error name the thing that is missing?
- Is a second run safe? An interrupted run? Two at once?
- What does it assume without checking: a tool, a version, an OS, a shell, the cwd, an env var, a network, a permission? Do the assumptions hold on every platform the project says it supports?
- Empty input, a path with spaces, a missing file, an upgrade from the previous version instead of a fresh install?

**Does the system hold together?**

- One fact, one home: is the same fact, list, or logic kept in two places with nothing enforcing that they agree? Do two mechanisms do one job?
- Which way do dependencies point? Cycles, one part everything leans on, coupling through shared state, files that always change together, an order that works by accident.
- Can one request, job, or event be followed end to end through a few files? Where does state change, and is that the only place?
- One error model, or does each layer invent its own? One home for config, or env vars, files, and constants that read each other?
- Is one concept called three names? Do the names disagree with the docs?
- What is absent that should exist: an uninstall, a test for the thing that breaks most, CI for the path users really take, a check that keeps mirrored lists in sync?

**Is it shaped so the next change is cheap?**

A module is anything with an interface and an implementation: a function, a script, a package. Its interface is everything a caller must know (inputs, order, error modes, config), not only its signature.

- **Depth.** A deep module puts a lot of behaviour behind a small interface; a shallow one has an interface about as complex as what it hides. Depth is how much a caller gets per thing they must learn, not a ratio of line counts. Deletion test: imagine the module gone. If the complexity vanishes, it was a pass-through; if it reappears in N callers, it earns its keep.
- **Seams.** A seam is where behaviour can be swapped without editing in place. One adapter behind it is a hypothetical seam, two is a real one. An interface invented "for testability" with one implementation forever is indirection.
- **Leaks.** One layer's types or concerns escaping into another: storage rows in handlers, framework objects in core logic, a caller that must know a callee's internals to use it.
- **Test surface.** The interface is the test surface. Functions extracted only to be testable while the bugs live in how they are called, tests that must change when the implementation changes, and modules untested because the setup hurts all point at the wrong shape.

**Could a simpler rule remove the cause?** (`/ica deep` only)

1. Set the current design aside. Given the same outcome and constraints today, what is the least work the system must do? Compare keeping it, fixing it locally and simplifying the rule or process. A change to a promised outcome needs a user decision.
2. Follow the consequences through every caller. Which workarounds, state, checks and manual steps would disappear together? Which responsibilities would move elsewhere? Weigh migration, compatibility, recovery and ongoing maintenance for each option. Prefer the smaller intervention when it delivers the same gain.
3. For a consequential redesign, have an independent read-only reviewer make the strongest case for keeping the current approach. Without delegation, do that pass yourself. Look for a real caller, old data or a failure path the simpler version would strand. Check the evidence yourself and discard proposals whose benefit disappears under that test.

**Verify every finding before it counts.** Open the cited lines yourself; a subagent's summary is a lead. A defect needs a concrete case: this input or state, this wrong result. Reproduce it when that is harmless. Check that nothing already covers it (a fallback, a retry, a CI job, a documented choice), then look for the reason the finding is wrong. What does not survive is dropped.

**Class each survivor:**

- **Broken:** does the wrong thing today, with the case that shows it.
- **Fragile:** works today and fails under a condition that will plausibly occur; name the condition.
- **Shape:** works, but its structure makes the next change costly or hides bugs.

Mark each as a **fix** (small, one right answer) or a **design** (several workable shapes, decisions needed first).

Rank Broken by damage, then Fragile by likelihood times damage, then Shape by gain against cost, with hot spots weighted up. Cap the menu at 10; a Broken item is never cut for the cap. Unproven hunches and the long tail go in the tail line. Dead code met on the way is not a finding; name it in the tail line for `lean`.

### 3. Present

In deep mode, group symptoms by cause in the same menu. Use the existing fields to show the required outcome and cost today, the smallest useful change, what falls away and what could be lost. For Shape, weigh the whole change, including the cost of switching.

```markdown
## ica: <repo>

<one or two lines: what the repo does and where the trouble concentrates>

### Broken
1. **<short title>** (`path/to/a.sh:42`, `path/to/b.sh`)
   Now: <what happens today and the case where it goes wrong, 1 to 3 sentences>
   Change: <what to do, in plain words, no code> (fix|design, <one line | one file | N callers>)
   Why: <one line: what stops breaking or gets easier>

### Fragile
2. ...

### Shape
3. ...

**Also noticed:** <one line: lower-priority hits, hunches not proven, dead code for `lean`>
```

Omit an empty group. No interface signatures, method names, or code in the menu; code belongs to step 4.

### 4. Work out the picks

ica proposes; it never edits a file and never commits. The pick chooses which items get worked out in full.

**Fix items.** For each, print the proposal: the files and lines that change and what replaces what (a short diff is fine here), the check that will prove it (a test that reproduces the defect, a command whose output shows it), every process the change touches, and the docs it makes stale. In deep mode the check also covers the strongest counterexample from step 2. Then stop.

**Design items,** one at a time. Do not improvise the design conversation: invoke `align deep` with these decisions on the tree: the constraints, the new shape and what sits behind it, which callers move, which tests survive and which die. Along the way:

- Sort the dependencies of the code being reshaped, since that decides how it gets tested:

  | Dependency | Test through |
  |---|---|
  | In-process (pure computation, memory) | the new interface directly, no adapter |
  | Has a local stand-in (embedded DB, temp dir) | the stand-in running in the test |
  | Own service across a network | a port with a production adapter and an in-memory one |
  | Third party | an injected port, mocked in tests |

- When the shape is open, design it twice: sketch three clearly different interfaces in plain words (the smallest possible one, the most flexible one, the one that makes the common caller trivial), compare them on depth and on where change would land, and recommend one.
- Tests are replaced, not layered: new tests go through the new interface and assert what callers can observe; the old tests on the shallow pieces are deleted.
- The settled design ends as a plan: plan mode for a multi-step refactor, the proposal form above for a one-file change.

**A pick rejected for a lasting reason** ("that split exists because X"): offer to record the reason in one line in the project's rationale home (project `CLAUDE.md`, lessons log, or ADR directory), so the next run reads it in step 1 and does not raise it again. Do not offer for "not now".

The run ends with the proposals. Making a change is ordinary work that starts on the user's explicit go, under the project's own rules.
