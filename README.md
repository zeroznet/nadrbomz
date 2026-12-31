<p align="center">
  <img src="assets/cracktro.svg" width="100%" alt="nadrbomz cracktro: a chrome NADRBOMZ logo decrypts between copper bars, release info types itself over a starfield and a rainbow sine scroller carries the greetz">
</p>

<p align="center">
  <a href="https://github.com/zeroznet/nadrbomz/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/zeroznet/nadrbomz/ci.yml?branch=main&style=flat-square&label=ci&labelColor=000000" alt="CI"></a>
  <a href="https://github.com/zeroznet/nadrbomz/commits/main"><img src="https://img.shields.io/github/last-commit/zeroznet/nadrbomz?style=flat-square&labelColor=000000&color=ff5fff" alt="Last Commit"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/zeroznet/nadrbomz?style=flat-square&labelColor=000000&color=875fff" alt="License"></a>
  <img src="https://img.shields.io/badge/shell-POSIX%20sh-00ffff?style=flat-square&labelColor=000000" alt="POSIX sh">
</p>

```text
 ░▒▓█ S P E C S █▓▒░

 PLATFORMS ..... Linux * FreeBSD * macOS * WSL
 NEEDS ......... git, zsh, curl or fetch
 OPTIONAL ...... claude + jq for the plugin bootstrap
 SHELL ......... POSIX sh, set -eu, no bashisms
 BACKUPS ....... a target that differs from the repo keeps one <target>.bak
 LICENSE ....... BSD-2-Clause
```

Personal shell and Claude Code environment bootstrap. One curl drops zsh, bash, tmux, screen, Neovim, SSH and Claude config onto a fresh box, then plays itself out like a 1990 crack release.

## ▓▒░ I N S T A L L ░▒▓

```sh
curl -fsSL https://raw.githubusercontent.com/zeroznet/nadrbomz/main/nadrbomz.sh | sh
```

FreeBSD base has no `curl`, so use `fetch`; the script falls back to it on its own:

```sh
fetch -q -o - https://raw.githubusercontent.com/zeroznet/nadrbomz/main/nadrbomz.sh | sh
```

To deploy files you have reviewed, run from a local clone instead of GitHub. Oh My Zsh, `zsh-autosuggestions` and the Claude plugins still come from their upstreams:

```sh
git clone https://github.com/zeroznet/nadrbomz.git && cd nadrbomz
NADRBOMZ_CLONE_URL="file://${PWD}" sh nadrbomz.sh
```

Missing `git`, `zsh` or a downloader stops the run before anything is touched and prints the install command for your package manager. The outro ends with `exec zsh` and the `chsh` line for your OS.

## ▓▒░ T H E &nbsp; R U N ░▒▓

The script shallow-clones this repo once and deploys every file from that one snapshot, so a run never mixes old and new files. Progress comes in six numbered sections with one `[ OK ]`, `[SKIP]` or `[WARN]` line per item. Git and installer chatter stays quiet and is replayed only when something fails.

### `01/06` S H E L L &nbsp; C O R E

- Oh My Zsh, installed unattended if missing, keeping the existing `~/.zshrc`
- `zsh-autosuggestions`, cloned or fast-forwarded in `$ZSH_CUSTOM/plugins`

### `02/06` D O T F I L E S

| Source | Target | Role |
|---|---|---|
| `zshrc_zero` | `~/.zshrc` | interactive zsh: Oh My Zsh, prompt, history |
| `zshenv_zero` | `~/.zshenv` | every zsh: `~/.local/bin` first on PATH, `XDG_RUNTIME_DIR` outside PAM logins, shared agent socket on WSL, bash globs, word splitting and `echo` for `zsh -c`, which Claude Code, Codex and OpenCode run |
| `bashrc_zero` | `~/.bashrc` | interactive bash, same prompt |
| `shell_aliases_zero` | `~/.shell_aliases` | aliases, functions, SSH agent and host bits shared by zsh and bash |
| `init.vim_zero` | `~/.config/nvim/init.vim` | Neovim |
| `tmuxrc_zero` | `~/.tmux.conf` | tmux |
| `screenrc_zero` | `~/.screenrc` | GNU Screen |
| `fastfetch_zero` | `~/.config/fastfetch/config.jsonc` | fastfetch |
| `ssh_config_zero` | `~/.ssh/config` | hosts and keepalive defaults |
| `gitignore_zero` | `~/.config/git/ignore` | global git excludes, and the baseline block every repo's `.gitignore` starts with |

### `03/06` W S L &nbsp; T O O L S

Only where the kernel release contains `microsoft`:

| Source | Target | Role |
|---|---|---|
| `ssh-key-ensure_zero` | `~/.local/bin/ssh-key-ensure` | starts one ssh-agent on a fixed socket and loads the key once per boot |
| `wt-connect_zero` | `~/.local/bin/wt-connect` | Windows Terminal remote tab: ensure the agent, then run an ssh alias |

In a local WSL session every Windows Terminal tab shares that agent and the passphrase is asked once. SSH logins and non-WSL hosts keep the forwarded agent or keychain.

### `04/06` C L A U D E &nbsp; C O N F I G

| Source | Target |
|---|---|
| `claude/skills/` | `~/.claude/skills/` |
| `claude/commands/` | `~/.claude/commands/` |
| `claude/scripts/` | `~/.claude/scripts/` |
| `claude/statusline-command.sh` | `~/.claude/statusline-command.sh` |
| `claude/settings.json` | `~/.claude/settings.json` |
| `dev/CLAUDE.md` | `~/dev/CLAUDE.md` |
| `dev/HOWTO.md` | `~/dev/HOWTO.md` |

Directories are merged into place, so a skill deleted here stays on the box until removed by hand.

The bootstrap expands the [menu rules](claude/menu.md) into each participating skill before copying it. The obsolete `skills/yt/yt.sh` is removed only if it matches the former shipped file.

Where a `codex` command exists, the same section sets up Codex CLI to use the same rules and skills; on any other host it does nothing and prints nothing. It never installs Codex.

| Target | What it gets |
|---|---|
| `~/.codex/config.toml` | `codex/config.toml`, followed by the `[projects."<path>"]` trust and `[tui.default_hosts."<path>"]` host tables of the config already there. Every other local setting is replaced and kept in `config.toml.bak`. All hosts use `gpt-6.3-astra` with medium reasoning effort and full access without approval prompts |
| `~/.codex/statusline.py` | With Python 3, the bootstrap deploys `codex/statusline.py` and appends `codex/statusline.toml` to the base config before those tables. Without Python 3, Codex keeps the built-in footer. |
| `~/.codex/AGENTS.md` | symlink to `~/dev/CLAUDE.md` |
| `~/dev/AGENTS.override.md` | `codex/AGENTS.override.md`, one line that keeps a Codex session started in `~/dev` from loading `CLAUDE.md` twice |
| `~/.codex/prune/` | `codex/prune/`, linked as `~/.agents/skills/prune` for explicit Codex cleanup |
| `~/.agents/skills/<name>` | symlink to `~/.claude/skills/<name>` for each skill in `claude/skills/` |
| `~/.config/systemd/user/codex-update.service` | `codex/codex-update.service` runs `codex update` only while `~/.local/bin/codex` points to the standalone package |
| `~/.config/systemd/user/codex-update.timer` | `codex/codex-update.timer` checks hourly and catches up once after downtime |

Rerun the bootstrap after installing the standalone CLI to enable hourly updates on hosts with an active systemd user manager, including WSL. Removing Codex leaves the timer in place. It skips each run until you install the standalone CLI again. Running sessions keep their version until you restart them.

Remote Control updates separately. If you pinned the daemon with `--from-cli`, run `codex app-server daemon update` once when idle to resume automatic updates. This can restart the daemon and interrupt work.

Claude `/prune` and Codex `$prune` preview their own data. Only `--apply` deletes. Claude keeps live sessions and shared state while running. Run `~/.claude/scripts/prune.sh --dry-run` from a shell after closing Claude to see shared caches and orphan projects, including their memory. Codex lists local rollout IDs, including archives, skips the current and writer-locked sessions and uses `codex delete --force` for the rest. It leaves shared history files, credentials, settings and database maintenance to Codex. Both commands scan again on apply.

The [custom Codex footer](https://github.com/openai/codex/blob/rust-v0.177.4/codex-rs/skills/src/assets/samples/create-statusline/SKILL.md) uses the experimental status line provider in Codex CLI 0.177.4. The local Python process reads usage from Codex. The bars show the percentage used for context, the five-hour limit and the weekly limit when available. They turn yellow at 50% and red at 80%. Times show how long until each limit resets. The rows below show the host, directory and Git state.

Anything else found at a link's path moves out of the way first: a skill directory to `~/.agents/skills.bak/<name>`, a rules file to `~/.codex/AGENTS.md.bak`. Other entries in `~/.agents/skills/` are left alone. Memory, history, credentials and plugins of the two clients stay separate.

#### OpenCode 2

On Debian 13 x86_64, run `sh ~/.claude/scripts/opencode.sh install` after the first bootstrap. It downloads the latest stable [OpenCode release](https://github.com/anomalyco/opencode/releases/latest), checks the archive against the release SHA-256 digest and links `~/.opencode/bin/opencode` as `~/.local/bin/opencode`. It needs curl or fetch, jq, tar and sha256sum. Rerun the helper to update. With no arguments it checks PATH. `remove` keeps settings, logins and sessions.

Rerun the bootstrap with `opencode` on PATH to deploy the files below. The bootstrap never installs or starts OpenCode. It respects `XDG_CONFIG_HOME` and backs up changed files as `.bak`. Sign in on each host. The bootstrap leaves `service.json`, remote access and credentials alone.

| Target | Source |
|---|---|
| `~/.config/opencode/opencode.json` | `opencode/opencode.json` selects GPT-6.3 Astra with medium reasoning, adds GPT-Live 1.1 and the Firecrawl and Playwright MCP servers, uses `/usr/bin/zsh` and allows all actions without prompts |
| `~/.config/opencode/cli.json` | `opencode/cli.json` sets the theme, selection copying, session display and tabs |
| `~/.config/opencode/plugins/usage-bars/tui.tsx` | `opencode/plugins/usage-bars/tui.tsx` replaces the prompt footer with activity, context, weekly limits, host, directory, Git changes, session title and shortcuts |

The Playwright server drives a Chromium window and needs the [website tools](#website-tools); without them OpenCode shows it as failed and works on. Its profile in `~/.local/share/playwright-mcp/profile` keeps the sign-ins made in that window. Never sync or commit it.

OpenCode discovers the shared Claude skills and falls back to `CLAUDE.md` where `AGENTS.md` is absent. The footer asks the local Codex app server for weekly usage. It uses the local Claude OAuth token to query Anthropic's usage endpoint, falling back to the Claude status line snapshot. It caches quota data for up to five minutes between tabs. Missing limits show as `—`.

#### Website tools

On Debian 13 x86_64, run `sh ~/.claude/scripts/web.sh install` in your own terminal. Rerun it to update. With no arguments it prints the installed versions. `remove` keeps apt packages, logins, settings and the browser profile.

| Tool | Source | Goes to |
|---|---|---|
| Node.js LTS with npm | nodejs.org, checksums signed by the Node.js releasers | `~/.local/share/node`, linked in `~/.local/bin`, where it takes precedence over Debian's `node` |
| [`cf`](https://github.com/cloudflare/cf), the Cloudflare CLI | npm, without install scripts | the same directory |
| [`playwright-mcp`](https://github.com/microsoft/playwright-mcp), browser control for OpenCode | npm, without install scripts | the same directory |
| Chromium, the browser it drives | Debian's `chromium` package, through sudo when missing | `/usr/bin/chromium` |
| [Impeccable](https://github.com/pbakaus/impeccable), the web design skill | the latest stable GitHub release, checked against its SHA-256 digest | `~/.claude/skills/impeccable` and `~/.claude/agents/`; with `codex` on PATH also `~/.agents/skills/impeccable` and `~/.codex/agents/` |

`cf` and `playwright-mcp` are the only tools installed from npm, because neither ships a standalone binary. Impeccable's edit hook is not installed. The skill downloads its engine to `~/.impeccable` on first use. The bootstrap leaves all of this alone. Sign in once per host with `cf auth login`.

### `05/06` C L A U D E &nbsp; P L U G I N S

Reads `settings.json`, registers each `extraKnownMarketplaces` entry the CLI does not know yet, then installs each `enabledPlugins` entry that is missing, at its current marketplace version. Plugin code is never vendored. Built-in plugins (`*@builtin`, such as `cc-plugin-you-should-know`) ship with the CLI and are only enabled through `settings.json`. Needs `claude` and `jq`; without either the section is skipped.

The official `codex@openai-codex` plugin is off in `settings.json`, so the bootstrap neither installs it nor checks its runtime; where it is already installed it stays installed and disabled. When it is on, its hooks run `node` on every session start, stop and end, so where Codex CLI or Node.js 18.18+ is missing the bootstrap disables it in the deployed `settings.json` and says so in one line; it installs nothing and never signs in. On Debian 13, run `sh ~/.claude/scripts/codex.sh install` in your own terminal (it unpacks the release package into `~/.codex/packages/standalone`, links it as `~/.local/bin/codex`, and uses sudo only to apt install missing curl or cosign), then `codex login`. `codex.sh remove` deletes the link and the package. Neither touches the plugin: to use it, set `codex@openai-codex` to `true` in `settings.json`, have Node.js 18.18+ installed, and run `/codex:setup` in a new Claude Code session; then use `/codex:review` or `/codex:rescue <task>`.

### `06/06` T E R M I N A L

FreeBSD's stale `xterm-256color` entry encodes the 8 base colours with an unconditional `setaf`, so bold plus a base colour renders as a heavier font instead of a bright colour. The script compiles a corrected entry into `~/.terminfo`. Where the entry is already right (Linux) it does nothing.

## ▓▒░ T H E &nbsp; S H O W ░▒▓

The banner above is the real intro. On a terminal of at least 75x25 the logo decrypts out of noise into a flowing chrome gradient between copper bars, release info types itself over a parallax starfield and a sine scroller carries the greetz. Any key skips to the final frame. Smaller terminals get that final frame held for 3 seconds. The outro closes with a scoreboard of deployed, skipped and warned items, the runtime and the next moves.

Colours, animation and holds apply only on a TTY. Setting `NO_COLOR`, `TERM=dumb` or piping the output gives plain text.

`assets/cracktro.svg` is rendered from the awk program inside `nadrbomz.sh`, so logo, palettes, credits and scroller text have one source. After changing the intro, regenerate it and commit both:

```sh
python3 assets/render-cracktro.py
```

## ▓▒░ G R E E T Z ░▒▓

ohmyzsh crew * zsh-users * tmux posse * neovim mafia * razor 1911 * fairlight * future crew * the black lotus * every sysop still running screen

## ▓▒░ L I C E N S E ░▒▓

BSD-2-Clause, see [LICENSE](LICENSE). Written by Robert Bopko ([zeroznet](https://github.com/zeroznet)) with Boba Bott (Claude).

<p align="center"><sub><i>zero fear. zero bloat. zeroznet.</i></sub></p>
