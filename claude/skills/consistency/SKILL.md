---
name: consistency
description: Audits a repository for inconsistent naming, placement, document roles, code conventions and handling of temporary output. Use when similar things follow different patterns or a name hides what something does. Proposes changes to outliers. Deep mode traces how the drift started and what keeps recreating it.
argument-hint: "[deep] [path, area, or pattern]"
---

# consistency

Someone who knows one example should be able to predict what its peers are called, where to find them and what they do. Find where that prediction fails and check whether the difference serves a purpose.

## Scope

Review the whole repository by default. A path, area or pattern narrows the findings. Look outside that focus for peers and dependencies, but keep changes in scope. Only a leading `deep` selects deep mode. Use `./deep` for a directory named deep.

Use `lean` for dead weight alone, `ica` for broken processes or architecture and `compress` for context cost. A useful file can still be in the wrong place. Stay with the consistency question.

## Output

Follow the [shared menu rules](../../menu.md).

## Compare peers

1. Read the project's rules, directory map and open work. Inventory tracked, untracked, hidden and ignored paths, including empty directories. Stay inside the project. Skip Git internals and private session data. Inspect generated and third-party trees as outputs or dependencies, without counting their contents as project conventions. State any gaps in coverage.
2. Group things by the job they do and who uses them. Compare peers across directories as well as siblings. Check actual inputs, outputs and callers before trusting a name. Start from any examples the user gave and look for the same pattern elsewhere.
3. Use the project's explicit rules first, then the prevailing practice within each group. Propose changing only the exceptions. Cite a representative peer and the outlier. Count independent examples when the majority is unclear. If no pattern wins, show the competing choices and ask before standardising.
4. Try to explain each difference. Check tool discovery, exact identifiers, platform constraints, public interfaces, compatibility and deliberate local choices. A hook matching a name proves a dependency. Check whether the name itself is required. Explain justified exceptions briefly, especially ones the user flagged. Leave uncertain cases unchanged and name the missing evidence.

## What to inspect

- **Names and layout.** Compare case, separators, terms, abbreviations, file roles and where related files live. A generator tied to one design can carry its name. A general tool still named after its first example can mislead its next caller.
- **Code and commands.** Compare classes, functions, parameters, flags, return values, errors and repeated ways of performing the same operation. Check language and framework conventions locally. Recommend the smallest change that makes comparable uses predictable.
- **Documents.** Compare a directory's stated purpose with its contents. Distinguish scratch notes, source evidence, decisions, reports and open plans. Check which conclusions and citations a reader still needs before proposing a move or consolidation.
- **Working files.** Identify the writer, readers and expected lifetime of each kind of output. Distinguish active state, disposable scratch space and material needed for a later step. For an open task, verify what its next step actually needs. Propose keeping only that minimum in the project's durable location and updating the task reference. Call out any loss or change in tracking before the pick.

## Deep mode

Trace each pattern through relevant Git changes, current plans and the code that produces it. Check whether an old constraint still applies. Follow a fresh run, a repeat and an interrupted run through the writer and its cleanup. Look for other producers of the same exception.

Propose correcting the cause together with its residue. For example, a test may remove its temporary child but leave a permanent empty parent. Compare how other tests allocate scratch space and check any filesystem requirements before adopting their approach. Prefer fixing the writer over adding a cleanup job.

## Recommendations and verification

Group findings by the decision the user can make. Show the prevailing pattern, the exception and the proposed result with concrete names or paths. Separate unrelated changes. If a fix would cross the requested boundary, explain what else it needs and wait for permission to expand the scope.

For each pick, update affected callers, documentation, tests and generators together. Check for collisions and case-only renames on the supported filesystems. Search for stale references from the project root. Verify the original consumer still works and repeat the comparison. For recurring output, check what the producer leaves behind using the project's permitted checks.
