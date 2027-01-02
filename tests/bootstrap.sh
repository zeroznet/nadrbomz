#!/usr/bin/env sh
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (Claude Opus 5.6)
# Run the bootstrap from the last commit into a fake home, then with Codex and OpenCode stubs.
set -eu

sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
trap 'exit 1' HUP INT TERM
home="$sandbox/home"
mkdir -p "$home" "$sandbox/tmp"
# The clients installed on this host must not change the result.
export HOME="$home" TMPDIR="$sandbox/tmp" PATH=/usr/bin:/bin NADRBOMZ_CLONE_URL="file://$PWD"
unset XDG_CONFIG_HOME ZSH ZSH_CUSTOM
step() { printf -- '-- %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# The first run deploys everything. The second proves that a rerun is clean,
# backs up an edited target, leaves an unchanged one without a backup and keeps
# the effort set by hand.
step "two runs into an empty home"
settings="$home/.claude/settings.json"
for pass in 1 2; do
  log="$sandbox/run-$pass.log"
  sh nadrbomz.sh >"$log" 2>&1 || { cat "$log"; die "nadrbomz.sh failed on pass $pass"; }
  cat "$log"
  grep -q 'WARNINGS \.\.\.\.\.\. 0$' "$log" || die "pass $pass reported warnings"
  if [ "$pass" = 1 ]; then
    printf '# local edit\n' >>"$home/.zshrc"
    jq '.theme = "local" | .modelSettings.test.effortLevel = "high"' "$settings" >"$sandbox/settings"
    cp "$sandbox/settings" "$settings"
  fi
done
grep -qx '# local edit' "$home/.zshrc.bak" || die "second pass did not back up the edited ~/.zshrc"
[ ! -e "$home/.zshenv.bak" ] || die "second pass backed up the unchanged ~/.zshenv"
jq -e '.modelSettings.test.effortLevel == "high" and .theme != "local"' "$settings" >/dev/null ||
  die "second pass must keep the local model settings and nothing else"

# The README Target column is the deploy list the script must match, so a deploy
# line dropped from nadrbomz.sh fails here. WSL tools deploy only on WSL kernels.
step "deploy list matches the README"
awk -F'|' '/^\| `[^`]+` \| `~\// { t=$3; gsub(/[ `]/, "", t); print substr(t, 3) }' README.md |
  sort >"$sandbox/readme-targets"
[ -s "$sandbox/readme-targets" ] || die "no deploy targets parsed from README.md"
awk '/^ *deploy_(file|tree) "\$\{CLONE_DIR\}\// {
  t = $3; gsub(/"/, "", t)
  sub(/^\$\{HOME\}\//, "", t); sub(/^\$\{CLAUDE_DIR\}\//, ".claude/", t); sub(/^\$\{DEV_DIR\}\//, "dev/", t)
  if ($1 == "deploy_tree") t = t "/"
  print t }' nadrbomz.sh | sort >"$sandbox/script-targets"
diff -u "$sandbox/script-targets" "$sandbox/readme-targets" ||
  die "deploy targets in nadrbomz.sh and the README tables differ"
while read -r target; do
  case "$target" in
    .local/bin/*) continue ;;
    */) [ -n "$(ls -A "$home/$target" 2>/dev/null)" ] ;;
    *)  [ -s "$home/$target" ] ;;
  esac || die "missing after bootstrap: ~/$target"
done <"$sandbox/readme-targets"
[ -s "$home/.oh-my-zsh/oh-my-zsh.sh" ] || die "Oh My Zsh is missing after bootstrap"

step "tools in ~/.local/bin win in zsh"
mkdir -p "$home/.local/bin" "$sandbox/system-bin"
for dir in "$home/.local/bin" "$sandbox/system-bin"; do
  printf '#!/bin/sh\n' >"$dir/node"
  chmod +x "$dir/node"
done
got="$(PATH="$sandbox/system-bin:$PATH" zsh -c 'command -v node')"
rm "$home/.local/bin/node"
[ "$got" = "$home/.local/bin/node" ] || die "zsh picked $got over ~/.local/bin/node"

step "deployed menus match the shared rules"
skills="$(grep -lxF 'Follow the [shared menu rules](../../menu.md).' claude/skills/*/SKILL.md)"
for skill in $skills; do
  awk '/^## / { menu = ($0 == "## Output"); next } menu && NF' "$home/.$skill" | diff -u claude/menu.md - ||
    die "$skill was deployed with different menu rules"
done

# The Codex block runs only where a codex command exists, so the runs above must
# have left no trace of it and a stub stands in for the CLI here.
step "Codex"
cx="$home/.codex"
agents="$home/.agents/skills"
units="$home/.config/systemd/user"
for file in "$cx" "$home/.agents" "$home/dev/AGENTS.override.md" "$units/codex-update.timer"; do
  [ ! -e "$file" ] || die "a run without codex deployed $file"
done
bin="$cx/packages/standalone/current/bin"
mkdir -p "$sandbox/stub" "$bin" "$agents/lean" "$agents/other" "$agents/prune"
touch "$agents/prune/legacy"
printf '#!/bin/sh\nexit 1\n' >"$bin/codex"
# shellcheck disable=SC2016
printf '#!/bin/sh\necho "$*" >>"$HOME/systemctl.log"\n' >"$sandbox/stub/systemctl"
chmod +x "$bin/codex" "$sandbox/stub/systemctl"
ln -s "$bin/codex" "$home/.local/bin/codex"
cat >"$cx/config.toml" <<'TOML'
model = "local"

[projects."/tmp/a"]
trust_level = "trusted"

[notice]
x = true

[projects."/tmp/b"]
trust_level = "trusted"

[tui.default_hosts."/tmp/a"]
"x" = "local"
TOML
for pass in 1 2; do
  log="$sandbox/codex-$pass.log"
  PATH="$sandbox/stub:$home/.local/bin:$PATH" sh nadrbomz.sh >"$log" 2>&1 ||
    { cat "$log"; die "nadrbomz.sh with codex failed on pass $pass"; }
  grep -i 'codex' "$log"
done
if grep -q ' OK .*codex' "$log"; then die "the second pass changed Codex files again"; fi
grep -Fxq -- '--user enable --now codex-update.timer' "$home/systemctl.log" || die "timer not enabled"
for unit in codex-update.timer codex-update.service; do cmp "codex/$unit" "$units/$unit"; done
guard="$(sed -n "s#%h#$home#g; s/^ExecCondition=//p" "$units/codex-update.service")"
# shellcheck disable=SC2086
$guard || die "standalone update skipped"
rm "$home/.local/bin/codex"
# shellcheck disable=SC2086
if $guard; then die "update allowed after removal"; fi
test -f "$home/.agents/skills.bak/prune/legacy"
for file in SKILL.md agents/openai.yaml prune.sh; do cmp "codex/prune/$file" "$agents/prune/$file"; done
cfg="$cx/config.toml"
for line in 'model = "gpt-6.3-astra"' 'approval_policy = "never"' 'sandbox_mode = "danger-full-access"' \
  'model_reasoning_effort = "medium"'; do
  grep -qxF "$line" "$cfg" || die "no $line in $cfg"
done
[ "$(grep -c '^trust_level = "trusted"$' "$cfg")" = 2 ] || die "project trust tables not carried over"
grep -A1 -Fx '[tui.default_hosts."/tmp/a"]' "$cfg" | grep -qx '"x" = "local"' || die "default host tables not carried over"
if grep -q '^model = "local"$\|^\[notice\]' "$cfg"; then die "local settings other than project trust survived"; fi
[ "$(readlink "$cx/AGENTS.md")" = "$home/dev/CLAUDE.md" ] || die "AGENTS.md is not a link to the workspace CLAUDE.md"
[ -s "$home/dev/AGENTS.override.md" ] || die "no ~/dev/AGENTS.override.md"
for dir in claude/skills/*/; do
  name="$(basename "$dir")"
  [ "$(readlink "$agents/$name")" = "$home/.claude/skills/$name" ] || die "skill $name is not linked"
  [ -s "$agents/$name/SKILL.md" ] || die "skill $name link is broken"
done
[ -d "$home/.agents/skills.bak/lean" ] || die "the old lean directory was not moved to skills.bak"
if [ ! -d "$agents/other" ] || [ -L "$agents/other" ]; then die "an unrelated skill directory was touched"; fi

step "Codex usage bars through the deployed config"
python3 - <<'PY'
import json, pathlib, subprocess, time, tomllib

cfg = tomllib.loads((pathlib.Path.home() / ".codex/config.toml").read_text())
provider = cfg["tui"]["status_line_provider"]
server = cfg["mcp_servers"][provider["server"]]
with subprocess.Popen([server["command"], *server["args"]], text=True,
                      stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
    def request(method, **params):
        msg = {"jsonrpc": "2.0", "id": 1, "method": method, "params": params}
        print(json.dumps(msg), file=proc.stdin, flush=True)
        return json.loads(proc.stdout.readline())["result"]

    request("initialize")
    tool, = request("tools/list")["tools"]
    assert tool["name"] == provider["tool"]
    entry, = tool["_meta"]["openai/ui"]["entrypoints"]
    assert entry["type"] == "statusline"
    uri = entry["resourceUri"]
    limit = {"window_minutes": 10080, "used_percent": 73, "resets_at": int(time.time()) + 101000}
    state = {"thread": {"usage": {"context": {"used_percentage": 54}}},
             "account": {"rate_limits": [{"limit_id": "codex", "secondary_limit": limit}]}}
    meta = {"com.openai/codex-statusline-state": state}
    data, = request("resources/read", uri=uri, _meta=meta)["contents"]
    assert data["uri"] == uri and data["mimeType"] == "application/json"
    model, ctx, week = json.loads(data["text"])["children"][0]["children"]
    assert ctx["children"][1]["children"] == ["▰▰▰▰▱▱▱▱"]
    assert week["children"][1]["children"] == ["▰▰▰▰▰▱▱▱"]
    assert week["children"][1]["props"]["color"] == "yellow"
    assert week["children"][2] == " 73% 1d4h"
PY

step "OpenCode"
cfg="$home/.config/opencode"
helper="$home/.claude/scripts/opencode.sh"
test ! -e "$cfg"
sh "$helper" --help
mkdir -p "$cfg"
printf '%s\n' '{"local":true}' >"$cfg/cli.json"
printf '%s\n' '{"private":true}' >"$cfg/service.json"
# shellcheck disable=SC2016
printf '#!/bin/sh\ntouch "$HOME/opencode-started"\n' >"$home/.local/bin/opencode"
chmod +x "$home/.local/bin/opencode"
export PATH="$home/.local/bin:$PATH"
sh "$helper"
for pass in 1 2; do
  log="$sandbox/opencode-$pass.log"
  sh nadrbomz.sh >"$log" 2>&1 || { cat "$log"; die "nadrbomz.sh with opencode failed on pass $pass"; }
  for file in opencode.json cli.json plugins/usage-bars/tui.tsx; do cmp "opencode/$file" "$cfg/$file"; done
  grep -Fxq '{"local":true}' "$cfg/cli.json.bak"
  grep -Fxq '{"private":true}' "$cfg/service.json"
  test ! -e "$cfg/opencode.json.bak"
  test ! -e "$home/opencode-started"
done
