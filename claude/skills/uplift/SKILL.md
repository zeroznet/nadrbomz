---
name: uplift
description: Sets a project up like the user's best projects of the same kind and like current practice. Works out the target's kind (game, CLI tool, system bootstrap, Go binary, private business repo) from the directory it runs in, finds the user's GitHub repos of that kind (cloning ones missing locally), learns from them how the user builds, ships, and works (CI, releases, repo hygiene, GitHub repo settings and rulesets, CLAUDE.md, TODO, commit and branch habits), looks for Claude connectors, MCP servers, and CLIs that would help, checks every concern against current best practice and latest stable versions on the web, then proposes what to add, upgrade, or delete. On a fresh empty directory it proposes the whole scaffold. Use when the user says "/uplift", "set this up like my other projects", "bring this repo up to date", "this project is outdated", "make it consistent with X", or "find MCPs, connectors, or CLIs that would help this project".
argument-hint: "[path] [--kind <kind>] [--ref repo,...]"
---

# uplift

## Purpose

The user's newest and best projects encode everything learned so far; older or fresh projects do not. uplift diffs **practice, not code**. It first decides what kind of project the target is, then learns from the user's projects of that kind (and from all of them for cross-cutting habits), checks that against what current practice and current releases say, and proposes the delta. The user picks; uplift applies.

Example: the user creates `~/dev/gamingspecialproject` and runs `/uplift`. uplift reads the directory name and whatever is in it, concludes it is a game, finds `Freelancers` and `Soulsbourne` on GitHub as peers, clones what is missing, learns how they handle engine CI, LFS, `.gitattributes`, GitHub rulesets, releases, CLAUDE.md, and TODO, looks up today's best practice for that engine, and proposes the scaffold.

Application logic and architecture are out of scope; that is `ica`.

## When NOT to use

- Code structure, module boundaries, refactors. Use `ica`.
- Bumping dependency versions inside one repo with no cross-project angle. Just do it (workspace CLAUDE.md #12).

## Inputs

- **Target:** the path argument, else the git root of cwd, else cwd itself (a fresh directory with no git yet is a valid target).
- **Kind:** `--kind <kind>` overrides detection.
- **References:** `--ref a,b` limits them to those repos. Default: every repo the user owns on GitHub plus every git repo directly under `~/dev`. The workspace `~/dev/CLAUDE.md` is always a reference and outranks any repo: it is the written rule, repos are only evidence of it.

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

### 1. Profile the target

Decide what the project is before comparing anything. Evidence, strongest first: the project's own README, CLAUDE.md, and notes; the GitHub description and topics if a remote exists (`gh repo view --json description,repositoryTopics,primaryLanguage,visibility`); stack markers (`*.csproj`/`*.sln`, `ProjectSettings/` (Unity), `project.godot`, `*.uproject`, `go.mod`, `package.json`, `pyproject.toml`, `Cargo.toml`, `*.sh`); the directory name.

Write the profile as one line: **kind** (game, CLI tool, desktop app, system bootstrap/dotfiles, network/infra tool, library, web, private business), **stack** (language, engine, runtime), **visibility** (public or private), **maturity** (empty, early, established). An empty directory has only its name to go on; if kind or stack still is not clear, ask one question through that tool with the likely options before going further. Every later step depends on this line.

### 2. Gather references

1. `gh api user -q .login` gives the owner. `gh repo list <owner> --limit 200 --json name,description,repositoryTopics,primaryLanguage,isPrivate,isFork,isArchived,pushedAt` lists every repo, private ones included. Skip forks and archived repos: they carry someone else's practice or a dead one.
2. Profile each reference the same way, from description, topics, and language first, files second.
3. Split them: **peers** share the target's kind or stack (a game with a game, a POSIX sh tool with a POSIX sh tool); **others** count only for cross-cutting habits (CLAUDE.md, TODO form, commit style, licence, GitHub settings, script conventions).
4. Local copy: use the repo under `~/dev` when it exists (a symlink counts; follow it). Otherwise clone it read-only into `~/.cache/upstream-refs/<owner>-<repo>/` with `gh repo clone <owner>/<repo> <dir> -- --filter=blob:none` (full history, lazy blobs: commit dates are evidence), or `git -C <dir> fetch` when that directory already exists. Clone every peer; clone others only when a cross-cutting concern needs their files.
5. Read each peer's GitHub-side setup, since it lives in no file: `gh api repos/<o>/<r>` (merge methods, delete-branch-on-merge, auto-merge, `security_and_analysis`), `gh api repos/<o>/<r>/rulesets` and branch protection on the default branch, `gh api repos/<o>/<r>/actions/permissions`, topics, description, homepage, releases (`gh release list`), and whether Dependabot alerts and secret scanning are on. Do the same for the target when it has a remote.

### 3. Inventory practice

For the target and every peer, list the practice artifacts present and the date each last changed (`git -C <repo> log -1 --format=%cs -- <path>`). The table is a floor, not a limit: anything that shows how a project is set up rather than what it does counts. Walk the peers' top level and dotfiles to find concerns the table misses.

| Concern | Typical evidence |
|---|---|
| CI | `.github/workflows/*` (triggers, permissions, action pins, matrix, caching, engine builds) |
| Release and supply chain | release workflows, artifact naming, signing, vuln scanning, dependabot or renovate |
| Repo hygiene | `.gitignore` (its top block must match the body of `nadrbomz/gitignore_zero`), `.gitattributes`, Git LFS, `.editorconfig` |
| Lint and format | shellcheck, golangci-lint, dotnet format, pre-commit, formatter configs |
| Scripts | attribution header, `set -eu`, helpers, `usage()`, POSIX vs bash |
| Docs and working method | project `CLAUDE.md`, README structure, LICENSE, TODO form, lessons log, HOWTO |
| Git habits | commit subject style, direct-to-main vs PR branches, tags and versioning (`git log --format='%cs %s' | head -50`) |
| GitHub settings | rulesets, merge methods, security features, Actions permissions, topics, description, visibility |
| Agent tooling | `.mcp.json`, `.claude/settings.json` (`enabledPlugins`, permissions), project skills, CLIs the README or scripts call; what is live now: `claude mcp list` (`codex mcp list` in Codex), `~/.claude/settings.json`, `nadrbomz/claude/settings.json` |
| Versions | action refs, base images, SDK and engine versions, toolchain pins |

### 4. Find the current practice per concern

**From the user's repos.** For each concern, the peer whose artifact changed most recently is the candidate for "how the user does it now". Commit dates are the evidence that the user learned something; project age is not. Read the candidate and the target side by side, and read the candidate's history (`git log --format='%cs %s' -- <file> | head`): its commit subjects are the rationale to cite. Keep a difference only when it is a practice, not that peer's own need. Port the idea to the target's stack, never the file wholesale. When two peers disagree and neither is clearly better, say which and let the user pick.

Removals count too. Something the target carries but peers deliberately dropped is a delete candidate: `git -C <ref> log --diff-filter=D --format='%cs %s' -- <path>` shows when and why.

**From the web, at `xt` + `now` depth.** For the target's kind and stack, search what current practice is (for a Unity game: CI with GameCI or self-hosted runners, LFS patterns, `.gitattributes` for YAML merge; for a Go CLI: reproducible builds, govulncheck, SLSA provenance) and the latest stable release of every pinned thing (workspace CLAUDE.md #7, #12). Use extended search for versions and anything that moves fast. Every claim gets a source with its date. Then hunt for why the user's own practice might be the better one before calling it outdated: a peer's choice with a commit subject explaining it outranks a generic blog post.

**Agent tooling, from the web.** Search for Claude connectors, MCP servers, and CLIs that would let Claude do real work on this target: read its platform (GitHub, the engine, a cloud or store API), run its toolchain, query its data, check its output. Sources: the official MCP registry, the Claude connectors directory, the vendor's own docs, and the stack's official CLIs. Keep a candidate only when it names a task this project actually has (a workflow it runs, a service it talks to, a check done by hand today); "might be handy" is not a task. Skip anything already live (step 3 row). Name the install channel of each: remote MCP server run by the vendor, official signed release binary, OS package, or a registry install (npm, npx, pip, uvx, pipx). Propose registry installs too, with a one-line security notice: they resolve unpinned dependencies from a registry that has seen hijacked publish credentials, so name a signed or vendor-hosted alternative when one exists. Each candidate cites the vendor source with its date, its maintainer (vendor or third party), and the auth it needs.

### 5. Classify and rank

Each finding is one of **add** (peers or current practice have it, target lacks it), **upgrade** (target has an older or weaker form), **delete** (target keeps what peers dropped or practice abandoned), or **align** (naming and cosmetic consistency, lowest priority). Mark the source of each: **peer** (cites a repo file or GitHub setting with its date), **rule** (cites workspace CLAUDE.md), or **external** (cites a dated web source, for things none of the user's repos do yet). A finding with none of the three is opinion: drop it.

Rank by what the change buys against its cost. Cap at 10 for an established target; an empty or early target has no cap, since the whole scaffold is the point, but group it by concern so the menu stays short.

### 6. Present

```markdown
## uplift: <target>

**Profile:** <kind>, <stack>, <visibility>, <maturity>
**Peers:** <repo (why it is a peer)>, ...; cloned now: <list or "none">

### <Concern>
1. **<short title>** (add|upgrade|delete|align, peer|rule|external)
   Now: `target/path` does <what>, or missing
   Change: <concrete edit in the target, or the `gh` command for a GitHub setting>
   Why: `Freelancers/.gitattributes` (<YYYY-MM-DD> "<commit subject>"), or <source, date>, does <what>; <one line on what that buys>

2. ...

**Also noticed:** <one line of lower-priority hits, plus anything the target does better than its peers>
```

Group by the concerns of step 3 and omit a concern with no finding. Open both sides before claiming a difference; a remembered layout is not evidence.

### 7. Apply the picks

- Edit the target only. References and clones in `~/.cache/upstream-refs/` are read-only.
- Adapt each change to the target's stack, names, and its own `CLAUDE.md`. New scripts get the attribution header. Sweep for references broken by deletes and renames (workspace CLAUDE.md #11).
- A fresh directory without git: `git init`, then the scaffold. Creating the GitHub repo and its visibility is the user's call: ask before `gh repo create`.
- Agent tooling: a project-scoped `.mcp.json` or `.claude/settings.json` entry is a target edit. Installing a CLI or MCP server on the host, adding a user-scope MCP (`claude mcp add -s user`), and changes to `nadrbomz/claude/settings.json` are host or workspace changes: show the exact verify-then-install lines per OS and run them only on a separate go. Claude connectors are enabled by the user in claude.ai settings; give the connector name and stop.
- GitHub settings are outward-facing. Show the exact `gh api` / `gh repo edit` commands and run them only after a separate explicit go, not on the pick alone.
- Verify locally what can run: `sh -n` and shellcheck for scripts, actionlint if installed for workflows, the project's build and test. CI behavior is only proven after a push; say which changes are unverified for that reason.
- One commit per item or per concern.
