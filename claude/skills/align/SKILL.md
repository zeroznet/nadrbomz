---
name: align
description: Resolves open intent, scope, and design decisions before work starts by asking the user concrete multiple-choice questions instead of choosing silently. Light mode asks one batch of up to N questions; deep mode walks the whole decision tree in dependency order and answers from the code before asking. Use when a task or plan has decisions that are implied but not locked, or when the user says "/align", "/align deep", "ask me questions first", or "interview me on this plan".
argument-hint: "[deep] [N]"
---

# align

## Purpose

Cut ambiguity before code happens. Either fast (a batch of up to 4 questions asked through the client's multiple-choice question tool (AskUserQuestion in Claude Code, request_user_input in Codex), markdown fallback when the tool is unavailable) or deep (walk every branch of the design tree in rounds, resolve decision dependencies, prefer reading the codebase over asking). Same skill, two intensities.

The win in both modes is the same: stop the agent from silently choosing for you, and stop the conversation from looping on ambiguities that compound.

## When NOT to use

- Trivial task with one obvious shape. Stay within the original request.
- Single decision already named and answered. Don't manufacture questions.
- Bug hunt. Debug it directly.
- Finding what is wrong with a repo. Use `ica`.

Work in the user’s language. Use the current request, files and decisions in this conversation. Do not search old chats. A question settles only the choice asked. Keep the original stopping point, including when another skill called you.

## Mode detection

| Invocation | Mode | Behavior | Stops when |
|---|---|---|---|
| `/align` | light | up to 4 questions via the question tool | user answers |
| `/align <N>` | light | up to `<N>` questions via the question tool | user answers |
| `/align deep` | deep | walk every decision branch in rounds | tree resolved |
| `/align deep <N>` | deep | deep mode capped at `<N>` rounds | tree resolved or `<N>` rounds hit |

`<N>` is a positive integer and selects count, never mode: `/align 10` is still light. Anything else falls back to the default for that mode.

## Light mode

### Workflow

1. **Read the room.** Look at the current task or plan in the conversation. Note explicit decisions, implicit ones, and gaps.
2. **Pick the top `<N>` ambiguities.** Default `<N>` is 4 if not specified. Prefer ambiguities where the wrong silent choice would cost real work.
3. **Generate questions with concrete options.** Each question: one short sentence, then 2–4 options that are *concretely different*, not three flavors of the same thing. For the widget, each option gets a short `label` and a `description` spelling out the concrete alternative; for the markdown fallback, the same options render as lettered `a)` `b)` `c)` `d)`. Free-text is always available: the widget provides it natively as "Other", so don't add an explicit "other" option yourself.
4. **Ask via the question tool.** One call, up to 4 questions; each question gets a short `header` chip, the question text, and the options from step 3. When `<N>` is greater than 4, chunk into consecutive calls of at most 4 questions each. If the tool is unavailable (non-interactive run), use the fallback format in the next section instead.
5. **Wait.** Do not start implementing. Do not "tentatively pick" a default, and never add "I'll go with X if you don't reply": if you would, the question wasn't needed. The whole point is the pick.
6. **Parse the answer.** Widget answers arrive structured, one selected label (or free-text via "Other") per question: apply them directly. The compact form `1c, 2a, 3 free-text answer, 4 skip` applies only to the markdown fallback; `skip` or empty there = leave that decision open unless the user delegated it.
7. **Return the choices** to the caller. Resume only work already authorized. Do not re-ask. Do not re-summarize the answers, and no "Great choice!": one short confirmation line is enough.

### Fallback format (no question tool)

Use only when the tool is unavailable, e.g. non-interactive runs. Same questions and options as the widget call, rendered as markdown instead.

```markdown
## align: <task>

### 1. <one-sentence question>
- a) <concrete option A>
- b) <concrete option B>
- c) <concrete option C>

### 2. <one-sentence question>
- a) <option A>
- b) <option B>

...

Answer with `1c, 2a, 3 ...` or free-text per item. `skip` leaves the decision open.
```

### Hard rules for light mode

- Options must differ in *outcome*, not in word choice. `a) shorter b) more concise c) tighter` is one option: rewrite the question.
- Never ask a question whose answer is already in the codebase, CLAUDE.md, an existing memory file, or earlier in this conversation. Look first; if the answer is there, cite it instead of asking.
- Never ask filler ("should we name it X or Y?") when the actual decision is upstream of naming.
- `<N>` is a ceiling, not a target. Never exceed it. Going below `<N>` is fine, and required when there are fewer real ambiguities; say so in one line.

## Deep mode

### Workflow

1. **Extract all decisions** from the plan or current discussion. A decision is anything where multiple options exist and one must be chosen before progress. Implicit decisions count.
2. **Build a decision tree.** Decisions that depend on other decisions are children.
3. **Find the frontier:** every open decision whose parents are settled. Those are the questions that can be asked now without guessing at an answer not yet given.
4. **Answer from the code first.** For each frontier decision, read the relevant files, docs, and memory. The answer is often already there, encoded in interfaces, types, tests, or existing call sites. When it is, cite the file and settle the fact. Keep product choices open unless the user or a project decision settled them. Settling a fact may move the frontier.
5. **Ask the rest of the frontier in one round,** in the format below.
6. **Apply the answers**, then recompute the tree. New decisions may have surfaced; old ones may now be irrelevant.
7. **Loop** until the frontier is empty: every branch visited, every fact looked up, nothing silently assumed. If `<N>` was supplied, stop after `<N>` rounds and report what is still open.
8. **Output the recap.**

### A round

Before the question, print two or three plain lines per decision, with no header and no tree dump: what is being decided and what hangs on it, what the code showed (file paths, or that it holds nothing relevant), and which alternative you recommend and why.

Then one question-tool call with one question per frontier decision (up to 4; a larger frontier takes consecutive calls). The options are the alternatives, each with its one-line tradeoff as the description, the recommended one first and labeled "(Recommended)". The call carries only questions and options; the reasoning stays in the lines above. If the tool is unavailable, list the alternatives as lettered options under each decision and end with `Answer with 1a, 2c, or free text.`

### Recap (deep, when done)

```markdown
## align: <task>

- **<decision>:** <choice>, <one-line reason> (`<file path>` or "asked")
- ...

**Still open:** <list, or "none">
```

### Hard rules for deep mode

- **Code before user.** Facts are your job, decisions are the user's. Asking what `git grep` would have answered wastes the user's attention.
- **Only the frontier.** A decision whose answer depends on one still open belongs to a later round, never this one.
- **State the recommendation.** It is a real opinion with a real reason. "Could go either way" is a failure: if it really could, the decision is too small to ask about.
- **No silent assumptions.** If a decision feels too small to ask, decide it explicitly and name it in the recap, so a later reader knows what was chosen and why.
- **Stop when done.** Don't manufacture decisions to pad the loop.

## Hand off

Return to the calling skill once. In particular, return design choices to the open `ica` item without restarting the audit. For a standalone discussion or plan, stop at the recap. Continue implementation only if the original task called for it and the required choices are settled.
