<!-- written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.5) -->

# CLAUDE.md: nadrbomz

Project-specific context for working in this repo. Workspace-wide rules in `/home/zero/dev/CLAUDE.md` still apply; this file only adds what is unique to nadrbomz.

`dev/CLAUDE.md` in this repo is that workspace file, deployed to `~/dev/CLAUDE.md` by the bootstrap. It is a payload, not instructions for this repo. This file is never deployed.

## Parallel lists

The deploy list lives in `nadrbomz.sh` (`deploy_file` / `deploy_tree` calls) and is mirrored in the Source/Target tables in `README.md`, under the matching `NN/06` section. Change both in the same commit; the CI smoke run fails when the two lists differ or a README target is not deployed.

The Codex block (`deploy_codex_config`) runs only where `codex` exists and is not part of that list; its targets are the second table under `04/06`, and `tests/bootstrap.sh` tests it with a stub. The OpenCode block (`deploy_opencode_config`) works the same way where `opencode` exists; its table is under `OpenCode 2` and the same test covers it.

The body of `gitignore_zero` (everything below its banner) is also copied verbatim to the top of each `~/dev` repo's `.gitignore`, so clones on hosts without the global file stay covered. Change it here first, then sync the copies. The tests check only the copy in this repo.

Edit the shared output rules in `claude/menu.md`. In menu skills, keep the link under `## Output` on its own line. The bootstrap expands it in the temporary clone. CI compares each deployed menu section to the source.

Adding or removing a numbered section in the script also renumbers the `NN/06` headings in `README.md`.

## Other hosts

A change reaches another host only through a push and a rerun of the nadrbomz one-liner there. Never tell Robert to `git pull` or copy files by hand.

`nadrbomz.sh` installs no tools or packages, since it must also run on FreeBSD. A skill or plugin that needs an external tool gets a helper script that reports what is missing and offers `install` and `remove` for Debian 13 only. Binaries go to `~/.local/bin`; sudo only for apt packages that cannot be installed otherwise. Robert runs those himself in his own terminal; Claude never does.

## Git

Push completed commits to `main` without asking, after `sh tests/run.sh` passes. CI runs the same command. Fetch and check the outgoing commits first. Never force-push. Other public posts still need approval.

## Banner

`assets/cracktro.svg` is generated from the intro awk inside `nadrbomz.sh` (logo, palettes, credits, scroller). After any intro change, run `python3 assets/render-cracktro.py` and commit the SVG with it. CI fails on a stale banner. `assets/social.png` is the GitHub social preview (Settings > Social preview), a still of the banner's final frame; reshoot it when the banner changes.

## Claude config

- `claude/settings.json` is the source of truth; the live `~/.claude/settings.json` is a deployed copy.
- Live `modelSettings.*.effortLevel` drift is intentional (Robert switches it by hand). The bootstrap keeps the live `modelSettings`, so a change to them in the repo reaches only hosts that do not have that model yet. Do not report it or sync it back.

## Shell

`nadrbomz.sh` is POSIX sh and must run on dash, bash, busybox ash and FreeBSD `sh`. Baseline is the oldest sh still in common use (dash in Debian 12 / Ubuntu 24.04), not current POSIX: `set -o pipefail` is POSIX.1-2024 but dash only has it since Debian `0.5.12-8`, so the script does without it. CI runs a current dash and will not catch this class of break; check the oldest supported shell before using anything beyond POSIX.1-2008.
