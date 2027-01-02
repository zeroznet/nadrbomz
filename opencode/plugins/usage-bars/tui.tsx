// scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
// OpenCode prompt footer: activity, usage bars, host, directory and Git state.
import { RGBA } from "@opentui/core"
import type { JSX } from "@opentui/solid"
import { Plugin } from "@opencode/plugin/tui"
import { createEffect, createMemo, createSignal, onCleanup } from "solid-js"
import { execFile, spawn } from "node:child_process"
import { promisify } from "node:util"
import { mkdir, readFile, rename, writeFile, stat, unlink } from "node:fs/promises"
import { homedir, hostname, userInfo } from "node:os"
import { join } from "node:path"

const run = promisify(execFile)
const host = userInfo().username + "@" + hostname().split(".")[0]
const red = "#ff7585", cyan = "#84cbfc"
const gray = "#aaaeb5", blue = "#83aaff", gold = "#ffaf00"

async function gitInfo(cwd: string) {
  async function git(...args: string[]) {
    const { stdout } = await run("git", ["--no-optional-locks", ...args], { cwd, timeout: 5000 })
    return stdout.trimEnd()
  }
  const lines = (await git("status", "--porcelain", "--branch", "--no-renames")).split("\n")
  let branch = lines.shift()!.slice(3).split("...")[0].replace(/^(No commits yet on |Initial commit on )/, "")
  if (branch.startsWith("HEAD ")) branch = await git("rev-parse", "--short", "HEAD")
  const unknown = lines.filter(s => s.startsWith("?? ")).length
  let added = 0, removed = 0
  if (lines.length > unknown) {
    const diff = await git("diff", "--no-ext-diff", "--no-textconv", "--numstat", "HEAD").catch(() => "")
    for (const line of diff.split("\n")) {
      const [a, b] = line.split("\t")
      added += Number(a) || 0
      removed += Number(b) || 0
    }
  }
  return { branch, unknown, added, removed, clean: !lines.length }
}

type Week = { percent: number, reset: number, at: number }
async function claudeWeek(): Promise<Week | undefined> {
  const dir = process.env.CLAUDE_CONFIG_DIR || join(homedir(), ".claude")
  const auth = JSON.parse(await readFile(join(dir, ".credentials.json"), "utf8")).claudeAiOauth
  if (!auth?.accessToken || auth.expiresAt <= Date.now()) return
  const response = await fetch("https://api.anthropic.com/api/oauth/usage", {
    headers: { authorization: "Bearer " + auth.accessToken, "anthropic-beta": "oauth-2025-04-20" },
    redirect: "error", signal: AbortSignal.timeout(8000)
  })
  if (!response.ok) return
  const w = (await response.json()).seven_day
  const reset = Date.parse(w?.resets_at) / 1000
  if (Number.isFinite(w?.utilization) && reset > Date.now() / 1000)
    return { percent: w.utilization, reset, at: Date.now() / 1000 }
}

async function localClaudeWeek(): Promise<Week | undefined> {
  const file = join(process.env.XDG_RUNTIME_DIR || "/tmp", "claude-usage.json")
  const data = JSON.parse(await readFile(file, "utf8"))
  const w = data.rate_limits?.seven_day
  if (w) return { percent: w.used_percentage, reset: w.resets_at, at: data.at }
}

function codexWeek() {
  return new Promise<Week | undefined>((resolve, reject) => {
    const child = spawn("codex", ["app-server"], { cwd: homedir(), stdio: ["pipe", "pipe", "ignore"], timeout: 8000 })
    child.on("error", reject)
    child.on("exit", () => resolve(undefined))
    child.stdin.on("error", reject)
    function send(method: string, id?: number, params = {}) {
      child.stdin.write(JSON.stringify({ method, id, params }) + "\n")
    }
    let pending = ""
    child.stdout.setEncoding("utf8").on("data", chunk => {
      const lines = (pending + chunk).split("\n")
      pending = lines.pop()!
      for (const line of lines) {
        try {
          const msg = JSON.parse(line)
          if (msg.id === 1) {
            send("initialized")
            send("account/rateLimits/read", 2)
          } else if (msg.id === 2) {
            const limits = msg.result?.rateLimitsByLimitId?.codex
            const w = [limits?.primary, limits?.secondary].find(v => v?.windowDurationMins === 10080)
            resolve(w && { percent: w.usedPercent, reset: w.resetsAt, at: Date.now() / 1000 })
            child.stdin.end()
            child.kill()
          }
        } catch (error) { reject(error); child.kill() }
      }
    })
    send("initialize", 1, { clientInfo: { name: "opencode_status", version: "1.0" } })
  })
}

// The WSL terminal tabs share a quota snapshot, never credentials.
async function sharedWeek(provider: "codex" | "claude"): Promise<Week | undefined> {
  const dir = process.env.XDG_RUNTIME_DIR || join(homedir(), ".cache", "opencode")
  if (!process.env.XDG_RUNTIME_DIR) await mkdir(dir, { recursive: true, mode: 0o700 })
  const file = join(dir, "opencode-" + provider + "-week.json")
  const lock = file + ".lock"
  const load = async () => {
    const data = await readFile(file, "utf8").then(JSON.parse).catch(() => undefined)
    const week: Week | undefined = data?.reset ? data : undefined
    const next = data?.retryAt ?? (week ? Math.min(week.at + 300, week.reset) : 0)
    return { week, fresh: Date.now() / 1000 < next }
  }
  const cached = await load()
  if (cached.fresh) return cached.week
  const stamp = await stat(lock).catch(() => undefined)
  if (stamp && Date.now() - stamp.mtimeMs > 15000) await unlink(lock).catch(() => {})
  try {
    await writeFile(lock, "", { flag: "wx", mode: 0o600 })
  } catch {
    return cached.week
  }
  try {
    const latest = await load()
    if (latest.fresh) {
      await unlink(lock)
      return latest.week
    }
    const current = await (provider === "claude" ? claudeWeek() : codexWeek()).catch(() => undefined)
    let week = current ?? latest.week
    if (!current && provider === "claude") {
      const local = await localClaudeWeek().catch(() => undefined)
      if (local && (!week || local.reset > week.reset ||
          (local.reset === week.reset && local.percent > week.percent))) week = local
    }
    const snapshot = current ?? { ...week, retryAt: Date.now() / 1000 + 300 }
    await writeFile(lock, JSON.stringify(snapshot))
    await rename(lock, file)
    return week
  } catch (error) {
    await unlink(lock).catch(() => {})
    throw error
  }
}

function shorten(s: string, width: number) {
  return s.length > width ? "…" + s.slice(1 - width) : s
}

const muted = "#959aa4", mint = "#59dbac", peach = "#ff9877", lilac = "#c6a1ff"
const frames = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"

const sky = "#69aaff", dim = "#677283", directoryBlue = RGBA.fromIndex(4)

function meter(label: string, tint: string, used: number | undefined, size: number) {
  const pct = used == null ? "—" : Math.round(used) + "%"
  const n = Math.min(size, Math.max(0, Math.round((used ?? 0) * size / 100)))
  const color = (used ?? 0) >= 80 ? "#ff6874" : (used ?? 0) >= 50 ? "#f5c64e" : tint
  return <span>
    <span style={{ fg: tint }}>{size ? label.padEnd(7) : label + " "}</span>
    <span style={{ fg: color }}>{"▰".repeat(n)}</span><span style={{ fg: "#414956" }}>{"▰".repeat(size - n)}</span>
    <span style={{ fg: used == null ? dim : color }}>{size ? pct.padStart(5) : pct}</span>
  </span>
}

function tokens(value: number) {
  return value >= 1000 ? Math.round(value / 100) / 10 + "k" : String(value)
}

function countdown(seconds: number) {
  const hours = Math.floor(seconds / 3600)
  const minutes = Math.floor(seconds / 60) % 60
  if (hours >= 24) return Math.floor(hours / 24) + "d " + hours % 24 + "h"
  if (hours) return hours + "h " + minutes + "m"
  return minutes ? minutes + "m" : "<1m"
}

export default Plugin.define({
  id: "usage-bars",
  setup(ctx) {
    return ctx.ui.slot({
      replace: "prompt.footer",
      render(props) {
        const [width, setWidth] = createSignal(ctx.renderer.width)
        const resize = () => setWidth(ctx.renderer.width)
        ctx.renderer.on("resize", resize)
        onCleanup(() => ctx.renderer.off("resize", resize))
        const location = () => (props.sessionID && ctx.data.session.get(props.sessionID)?.location) || ctx.location || ctx.data.location.default()
        const cwd = createMemo(() => location()?.directory || process.cwd())
        const [git, setGit] = createSignal<Awaited<ReturnType<typeof gitInfo>>>()
        const [claude, setClaude] = createSignal<Week>()
        const [codex, setCodex] = createSignal<Week>()
        const [now, setNow] = createSignal(Date.now() / 1000)
        const [context, setContext] = createSignal<{ id: string, used: number, limit: number }>()
        function refreshLimits() {
          setNow(Date.now() / 1000)
          sharedWeek("claude").then(w => { if (w) setClaude(w) }).catch(() => {})
          sharedWeek("codex").then(w => { if (w) setCodex(w) }).catch(() => {})
        }
        refreshLimits()
        const clock = setInterval(refreshLimits, 30000)
        onCleanup(() => clearInterval(clock))
        createEffect(() => {
          const dir = cwd()
          const id = props.sessionID
          const running = id && ctx.data.session.status(id) === "running"
          let disposed = false
          async function refresh() {
            const result = await gitInfo(dir).catch(() => undefined)
            if (!disposed) setGit(result)
          }
          refresh()
          const timer = setInterval(refresh, running ? 30000 : 15000)
          onCleanup(() => { disposed = true; clearInterval(timer) })
        })
        createEffect(() => {
          const id = props.sessionID
          if (!id) { setContext(undefined); return }
          const running = ctx.data.session.status(id) === "running"
          let disposed = false
          const measure = () => ctx.client.experimental.session.contextUsage({ sessionID: id, includeText: false }).then(({ window }) => {
            if (!disposed && window.limit) setContext({ id, used: window.measured, limit: window.limit })
          }).catch(() => {})
          measure()
          const timer = running ? setInterval(measure, 15000) : undefined
          onCleanup(() => { disposed = true; clearInterval(timer) })
        })
        const available = () => props.sessionID ? width() : Math.min(width(), 76)
        const activity = createMemo(() => {
          const id = props.sessionID
          const sessions = ctx.data.session
          const info = id && sessions.get(id)
          const family = id ? [id, ...sessions.family(id).filter(other => other !== id)] : []
          const waiting = family.some(key => sessions.permission.list(key)?.length || sessions.form.list(key)?.length)
          const busy = family.filter(key => sessions.status(key) === "running")
          const running = !!id && busy.includes(id)
          const workers = busy.length - Number(running)
          const shells = id ? ctx.data.shell.list(location()).filter(
            shell => shell.metadata.sessionID === id && shell.status === "running"
          ).length : 0
          return { waiting, running, workers, shells, outcome: info ? info.outcome : undefined }
        })
        const [tick, setTick] = createSignal(Date.now())
        const animated = createMemo(() => !activity().waiting && (activity().running || activity().workers > 0))
        createEffect(() => {
          if (!animated()) return
          setTick(Date.now())
          const timer = setInterval(() => setTick(Date.now()), 120)
          onCleanup(() => clearInterval(timer))
        })
        const room = () => Math.max(1, available() - 8)
        const wide = () => room() >= 68
        const left = () => Math.min(48, Math.floor(room() * 0.47))
        const size = () => Math.min(16, Math.max(6, room() - left() - 30))
        const path = () => cwd() === homedir() ? "~" : cwd().replace(homedir() + "/", "~/")

        const status = () => {
          const { waiting, running, workers, shells, outcome } = activity()
          const limit = wide() ? left() : room()
          let color = mint, icon = "●", label = "Ready"
          if (waiting) {
            color = lilac; icon = "◆"; label = "Input required"
          } else if (running || workers) {
            color = running ? red : sky
            icon = frames[Math.floor(tick() / 120) % frames.length]
            label = running ? "Working" : "Background"
          } else if (outcome === "failed") {
            color = red; icon = "×"; label = "Error"
          } else if (outcome === "interrupted") {
            color = gray; icon = "■"; label = "Stopped"
          } else if (outcome === "succeeded") {
            icon = "✓"; label = "Done"
          }
          const shellCount = shells ? "  $ " + shells + (shells === 1 ? " shell" : " shells") : ""
          const agentCount = workers ? "  ↓ " + workers + (workers === 1 ? " agent" : " agents") : ""
          const compact = label.length + 5 + shellCount.length + agentCount.length > limit
          return <span>
            <span style={{ fg: "#10141a", bg: color }}>{" " + icon + " "}</span>
            <span style={{ fg: color, bg: "#262c34" }}>{" " + label + " "}</span>
            <span style={{ fg: cyan }}>{compact && shells ? "  $" + shells : shellCount}</span>
            <span style={{ fg: blue }}>{compact && workers ? "  ↓" + workers : agentCount}</span>
          </span>
        }
        const workspace = () => {
          const limit = wide() ? left() : room()
          const showHost = limit >= host.length + 14
          return <span>
            {showHost ? <span><span style={{ fg: gold }}>{host}</span>{"  ›  "}</span> : ""}
            <span style={{ fg: directoryBlue, bold: true }}>{shorten(path(), limit - (showHost ? host.length + 7 : 1))}</span>
          </span>
        }
        const branch = () => {
          const g = git()
          if (!g) return <span>{wide() ? "—" : ""}</span>
          const count = g.unknown ? "  ?" + g.unknown : ""
          const add = g.clean ? "  ✓" : g.added ? "  +" + g.added : ""
          const del = g.removed ? "  −" + g.removed : ""
          const limit = (wide() ? left() : room()) - count.length - add.length - del.length
          return <span>
            <span style={{ fg: blue }}>{shorten(g.branch, Math.max(4, limit - 1))}</span>
            <span style={{ fg: cyan }}>{count}</span><span style={{ fg: mint }}>{add}</span><span style={{ fg: red }}>{del}</span>
          </span>
        }
        const shortcuts = () => {
          let space = wide() ? room() : Math.max(8, room() - 24)
          const items = []
          const title = (props.sessionID && ctx.data.session.get(props.sessionID)?.title) || ""
          const limit = wide() ? Math.max(16, space - 56) : Math.floor(space / 2)
          if (title && limit >= 4) {
            const name = title.length > limit ? title.slice(0, limit - 1) + "…" : title
            items.push(<span style={{ fg: "#ff8fd0", bold: true }}>{name}</span>)
            space -= name.length
          }
          function key(name: string, label: string, color = cyan) {
            const gap = items.length ? "  " : ""
            if (space < gap.length + name.length + 2) return
            const caption = wide() && space >= gap.length + name.length + 3 + label.length ? " " + label : ""
            items.push(<span>{gap}<span style={{ fg: color, bg: "#242b34" }}>{" " + name + " "}</span>{caption}</span>)
            space -= gap.length + name.length + 2 + caption.length
          }
          key("ctrl+p", "commands")
          key("shift+tab", "agents")
          if (activity().running) key("esc", "interrupt", gold)
          return items
        }
        const ctxMeter = () => {
          const c = context()
          const current = c?.id === props.sessionID ? c : undefined
          const used = current && current.used * 100 / current.limit
          return <span>{meter("ctx", mint, used, wide() ? size() : 0)}
            {wide() && current ? "  " + tokens(current.used) + "/" + tokens(current.limit) : ""}
          </span>
        }
        function weekly(label: string, color: string, w?: Week) {
          const valid = w && w.reset > now() ? w : undefined
          const reset = valid && room() >= 56 ? "  ↻ " + countdown(valid.reset - now()) : ""
          return <span>{meter(label, color, valid?.percent, wide() ? size() : 0)}{reset}</span>
        }
        function line(first: () => JSX.Element, second: () => JSX.Element) {
          return <box flexDirection="row" height={1}>
            <text width={left()} fg={dim}>{first()}</text>
            <text fg={muted}><span style={{ fg: "#46505e" }}>{"│  "}</span>{second()}</text>
          </box>
        }
        return <box flexDirection="column" paddingLeft={1} width="100%">
          {() => wide() ? <box flexDirection="column">
            {line(status, ctxMeter)}
            {line(workspace, () => weekly("codex", sky, codex()))}
            {line(branch, () => weekly("claude", peach, claude()))}
          </box> : <box flexDirection="column">
            <text fg={muted}>{ctxMeter()}{"  "}{weekly("codex", sky, codex())}{"  "}{weekly("claude", peach, claude())}</text>
            <text fg={dim}>{workspace()}</text>
            {() => git() ? <text>{branch()}</text> : null}
          </box>}
          <text fg={muted}>{() => wide() ? null : <span>{status()}{"  "}</span>}{shortcuts()}</text>
        </box>
      }
    })
  }
})
