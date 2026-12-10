---
name: compress
description: Rewrites one always-loaded text file (CLAUDE.md by default; also a rules file, skill, agent file, or notes file) at maximum information density into <name>.compressed.md, keeping every rule and fact, proves mechanically that nothing was lost, and prints words and estimated tokens before and after. The original changes only on the user's ok. Use when the user says "/compress", "/compress <file>", "this file is bloated", "shorten CLAUDE.md", or "cut the tokens this file costs".
argument-hint: "[file]"
---

# compress

## Purpose

A file that loads into every session costs its tokens every time, so each wasted word is paid for again and again. compress rewrites one such file so it says the same in fewer words, and proves the rewrite lost nothing before the user decides whether it replaces the original.

It never adds, drops, or changes a rule. A file that is already dense yields a few percent; compress says so and names where the words really are.

## When NOT to use

- Deleting content that is stale, finished, or no longer true. Use `lean`.
- Capturing new knowledge into the file. Use `calibrate`.
- A file that is a deployed copy of another (a workspace `CLAUDE.md` deployed by nadrbomz, a synced config). Compress its source, in the source's repo, and only on explicit request.

## Scope

- **Target:** the file given as argument, else `./CLAUDE.md`. One file a run.
- **Output:** `<name>.compressed.md` beside the target.
- A file the target imports with `@` is a target of its own and is not followed.

## Steps

### 1. Read

Read the target whole and count its words with `wc -w`. Then find what else reads it, since those strings must survive as they are:

```sh
git grep -n -F "$(basename "$target")" -- . ":!$target"
```

Open each hit and note every heading, label, and line that a hook, script, CI job, skill, or agent file matches or cites: a line a hook greps for, a section name another file points at, a table a script parses, an `@` import.

### 2. Rewrite

Keep, in the same order and under the same headings:

- every rule, fact, number, name, path, identifier, example, and exception, and every qualifier that narrows a rule (never, only, at most, unless, until, before, after);
- a rule's reason, where it has one;
- tables, code blocks, frontmatter, `@` imports, and the strings found in step 1, character for character.

Cut:

- words that carry nothing: openers ("note that", "in order to", "it is important that"), a clause that repeats its neighbour, a label that repeats its heading;
- a fact stated twice in the file: it stays where it is used first, in its fuller form;
- a long turn where a short one says the same.

Never:

- write telegraphic text. A sentence keeps its verb, and keeps an article or pronoun wherever dropping it lets the rule read two ways. People read these files too;
- merge two rules whose scope or actor differs, or split one rule across two places;
- reword a term the project uses as a name (a label, a role, a file's nickname, a table's row name);
- add a rule, fix a contradiction, or drop a rule that looks stale. Each of those is a finding for step 4.

### 3. Prove

With `a` the target and `b` the output, this must print nothing. It lists every code span, number, and heading the output lost:

```sh
t=$(mktemp)
for re in '`[^`]*`' '[0-9]+([.,][0-9]+)*' '^#+ .*'; do
  grep -oE "$re" "$a" | sort -u >"$t.a"
  grep -oE "$re" "$b" | sort -u >"$t.b"
  comm -23 "$t.a" "$t.b"
done
```

This lists the capitalised words the output lost; every one that is a name and not the first word of a sentence goes back in:

```sh
grep -oE '[A-Z][A-Za-z0-9]+' "$a" | sort -u >"$t.a"
grep -oE '[A-Z][A-Za-z0-9]+' "$b" | sort -u >"$t.b"
comm -23 "$t.a" "$t.b"
rm -f "$t" "$t.a" "$t.b"
```

Then read the two files side by side, one section at a time, and count the bullets and table rows of each section: the counts match, or the reply names each bullet that was split or joined. A check that fails is mended in the output, and all of them run again.

### 4. Report

Reply in the user's language with one table, then at most five lines:

```
| | Before | After | Saved |
|---|---|---|---|
| Words | <wc -w of the target> | <wc -w of the output> | <percent> |
| Tokens (words x 1.3) | <n> | <n> | <difference> |
```

Under the table: which checks passed, then the findings, one line each, as questions for the user:

- a contradiction between two rules, or a rule a later one overrides;
- a rule or fact that another loaded file also holds (name both places): one home and a pointer would save its words;
- a section that only some kinds of work need: moved to a file read on need, with a pointer left behind, it would leave every other session lighter. Give its word count.

Under 10 % saved the file is not bloated: say so, recommend no swap, point at the findings as the place the words are, and delete the output in the same turn.

### 5. Swap

The original is replaced only on the user's ok given after the table. Before the swap, a fresh subagent that has not seen this session reads both files and lists every rule, fact, or exception the original holds that the output lacks or weakens; each one is mended. Where no subagent tool is available, do that pass yourself, section by section, reading the original first.

Then move the output over the original and run whatever in the project checks that file (a lint, a hook's test, a tidy script found in step 1). Commit by the repo's own rules, with the file and the words saved in the message.

On a no, or with no answer by the end of the turn's work, delete the output: `<name>.compressed.md` is never committed and never stays on disk between sessions.
