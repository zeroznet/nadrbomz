---
name: compress
description: Finds every file a session in the current repo loads into context (CLAUDE.md files up the tree, CLAUDE.local.md, rules files, their @ imports, the auto-memory index, and the descriptions of skills, commands, and agents), measures what each costs, rewrites the ones this repo owns at maximum information density, and proves mechanically that no rule, fact, number, name, or heading was lost. Also finds rules held in two loaded files and sections only some work needs. Changes a file only on the user's pick. Use when the user says "/compress", "/compress <file>", "this file is bloated", "shorten CLAUDE.md", "what loads into context here", or "cut the tokens this repo costs".
argument-hint: "[file,...]"
---

# compress

## Purpose

A file that loads into every session costs its tokens every time, so each wasted word is paid for again and again. compress finds everything a session in this repo loads, shows what each file costs, and rewrites the ones this repo owns so they say the same in fewer words. Each rewrite is proven to have lost nothing before the user decides whether it replaces the original.

It never adds, drops, or changes a rule. A file that is already dense yields a few percent; compress says so and names where the words really are.

## When NOT to use

- Deleting content that is stale, finished, or no longer true. Use `lean`, and run it first: there is no point compressing what is about to go.
- Capturing new knowledge into a file. Use `calibrate`.

## Scope

- **Target:** the files given as arguments, else every loaded file of the repo at the git root of cwd.
- **Owned:** a file tracked in this repo, or this project's auto-memory when the session has one. Only owned files are rewritten.
- **Inherited:** a loaded file that lives elsewhere (a workspace or user `CLAUDE.md`, user-level skills) or is a deployed copy of another file. It is measured and listed with the repo that owns its source, never rewritten from here. In the repo that holds the source (`nadrbomz` for `dev/CLAUDE.md` and `claude/skills/`), the source is owned.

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

### 1. Find what loads

List every file a session started in this repo puts into context, whether or not anyone asked for it. Check each place; skip the ones that do not exist.

| Loads | Where to look |
|---|---|
| Always, whole | `CLAUDE.md` and `CLAUDE.local.md` at the git root and in every directory above it up to `~`, `~/.claude/CLAUDE.md`, and each file any of them imports with `@`, followed through further imports |
| Always, whole | `.claude/rules/*.md` and `~/.claude/rules/*.md` without a `paths:` frontmatter |
| When a matching file is touched | rules files with `paths:`, and a `CLAUDE.md` in a subdirectory |
| Always, index only | the project's auto-memory `MEMORY.md` (the directory named in the system prompt); its entry files load on recall |
| Always, description only | the `description` of every skill, command, and agent: `.claude/skills/*/SKILL.md`, `.claude/commands/*.md`, `.claude/agents/*.md`, the same under `~/.claude/`, and those of enabled plugins. The body loads only when one is invoked |

The table is Claude Code's loading. A Codex session loads `~/.codex/AGENTS.md`, then one file per directory from the git root down to cwd (`AGENTS.override.md`, else `AGENTS.md`, else a name in `project_doc_fallback_filenames`), nothing above the git root, and the `description` of every skill under `~/.agents/skills/` and `.agents/skills/`.

The session's own context is evidence too: an instruction file or skill listing shown there loads, whatever the table says.

For each file record its words (`wc -w`; for a description, the words of that field), est. tokens (words x 1.3), when it loads, and whether it is owned or inherited. A deployed copy counts once, under its source.

Then find what else reads each owned file, since those strings must survive as they are:

```sh
git grep -n -F "$(basename "$target")" -- . ":!$target"
```

Open each hit and note every heading, label, and line that a hook, script, CI job, skill, or agent file matches or cites: a line a hook greps for, a section name another file points at, a table a script parses, an `@` import, a block another file mirrors word for word.

### 2. Rewrite each owned file

Write every rewrite into a fresh `mktemp -d` directory, never beside the target. Rewrite a skill, command, or agent file's `description` only, unless the file itself was given as an argument; its body is not paid for until it runs.

Keep, in the same order and under the same headings:

- every rule, fact, number, name, path, identifier, example, and exception, and every qualifier that narrows a rule (never, only, at most, unless, until, before, after);
- a rule's reason, where it has one;
- tables, code blocks, frontmatter keys, `@` imports, and the strings found in step 1, character for character;
- in a `description`, every trigger phrase and every skill or command name, since the description decides when it is invoked.

Cut:

- words that carry nothing: openers ("note that", "in order to", "it is important that"), a clause that repeats its neighbour, a label that repeats its heading;
- a fact stated twice in the file: it stays where it is used first, in its fuller form;
- a long turn where a short one says the same.

Never:

- write telegraphic text. A sentence keeps its verb, and keeps an article or pronoun wherever dropping it lets the rule read two ways. People read these files too;
- merge two rules whose scope or actor differs, or split one rule across two places;
- reword a term the project uses as a name (a label, a role, a file's nickname, a table's row name);
- add a rule, fix a contradiction, or drop a rule that looks stale. Each of those is a finding for step 4;
- shorten one copy of a mirrored block. It changes in every copy or in none.

### 3. Prove each rewrite

With `a` the target and `b` its rewrite, this must print nothing. It lists every code span, number, and heading the rewrite lost:

```sh
t=$(mktemp)
for re in '`[^`]*`' '[0-9]+([.,][0-9]+)*' '^#+ .*'; do
  grep -oE "$re" "$a" | sort -u >"$t.a"
  grep -oE "$re" "$b" | sort -u >"$t.b"
  comm -23 "$t.a" "$t.b"
done
```

This lists the capitalised words the rewrite lost; every one that is a name and not the first word of a sentence goes back in:

```sh
grep -oE '[A-Z][A-Za-z0-9]+' "$a" | sort -u >"$t.a"
grep -oE '[A-Z][A-Za-z0-9]+' "$b" | sort -u >"$t.b"
comm -23 "$t.a" "$t.b"
rm -f "$t" "$t.a" "$t.b"
```

Then read the two files side by side, one section at a time, and count the bullets and table rows of each section: the counts match, or the menu item names each bullet that was split or joined. A check that fails is mended in the rewrite, and all of them run again.

A rewrite that saves under 10 % means the file is not bloated: it is no menu item, its draft is deleted, and the file is named in the tail line.

### 4. Look across the files

Compression inside one file is the small win. With all loaded files read, look for the large ones:

- **Held twice:** a rule or fact that two loaded files both state, an inherited one included. One home and a pointer saves its words; the home is the file that loads wherever the rule applies.
- **Needed sometimes:** a section of an always-loaded file that only some kinds of work need (a release procedure, one tool's quirks). Moved to a file read on need, or to a rules file with `paths:`, with a one-line pointer left behind, it leaves every other session lighter.
- **Contradiction:** two loaded rules that disagree, or one a later file overrides. compress does not settle it; it goes in the tail line as a question.

### 5. Present

Open with the cost table, every loaded file in it, largest first:

```markdown
## compress: <repo>

<one line: est. tokens every session pays here, and how many of them this repo owns>

| File | Loads | Words | Est. tokens | Owner |
|---|---|---|---|---|
| `CLAUDE.md` | always | <n> | <n> | this repo |
| `~/dev/CLAUDE.md` | always | <n> | <n> | `nadrbomz` (`dev/CLAUDE.md`) |
| skill descriptions (<count>) | always | <n> | <n> | <owner> |

### Compress
1. `<file>`: <words before> -> <words after>, saves est. <n> tokens/session (<percent>); checks pass

### Move out
2. `<file>` > "<section>" (<n> words): <which work needs it> -> `<new file>`, pointer left behind

### Held twice
3. "<rule, quoted short>": in `<file>` and `<file>` -> stays in `<file>`, saves <n> words

**Already dense:** <files under 10 %>. **Contradictions:** <one question each, or "none">
```

A user who wants to see a rewrite before picking gets the diff of that one file on request.

### 6. Apply the picks

- **Compress:** before the swap, a fresh subagent that has not seen this session reads the original and the rewrite and lists every rule, fact, or exception the original holds that the rewrite lacks or weakens; each one is mended and step 3 runs again. Where no subagent tool is available, do that pass yourself, section by section, reading the original first. Then move the rewrite over the original.
- **Move out, Held twice:** make the move, leave the pointer, and sweep for references to the moved section or the removed copy (workspace CLAUDE.md #11).
- A mirrored block or a deployed copy changes at its source and in every copy the repo holds, in the same commit.
- Run whatever in the project checks the changed files (a lint, a hook's test, a tidy script found in step 1).
- Delete the `mktemp -d` directory, picked or not. No draft stays on disk and none is ever committed.
- One commit per file, with the words saved in the message.

The report adds the est. tokens saved per session in total.
