#!/usr/bin/env python3
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
# Codex footer: a stdio MCP server that renders usage bars, host, directory and Git state.

import getpass
import json
import os
import socket
import subprocess
import sys
import threading
import time

URI = "ui://usage-bars/footer"
TOOL = {
    "name": "statusline",
    "title": "Usage bars",
    "description": "Display Codex usage and workspace details in the terminal footer.",
    "inputSchema": {"type": "object", "properties": {}},
    "_meta": {"openai/ui": {"entrypoints": [{"type": "statusline", "resourceUri": URI}]}},
}
HOST = f"{getpass.getuser()}@{socket.gethostname().split('.')[0]}"


def text(value, color):
    return {"type": "text", "props": {"color": color}, "children": [value]}


def row(items):
    return {"type": "row", "props": {"gap": 2, "rowGap": 0, "wrap": "wrap"}, "children": items}


def countdown(reset):
    minutes = max(0, (reset - int(time.time())) // 60)
    hours = minutes // 60
    if hours >= 24:
        return f"{hours // 24}d{hours % 24}h"
    return f"{hours}h" if hours else f"{minutes}m"


def bar(label, used, reset=None):
    pct = round(used)
    filled = min(8, max(0, pct * 8 // 100))
    color = "red" if pct >= 80 else "yellow" if pct >= 50 else "green"
    blocks = text("▰" * filled + "▱" * (8 - filled), color)
    suffix = f" {pct}%"
    if reset is not None:
        suffix += " " + countdown(reset)
    return {"type": "text", "children": [label + " ", blocks, suffix]}


def git(cwd, *args, timeout=1):
    return subprocess.check_output(
        ["git", "--no-optional-locks", *args], cwd=cwd,
        stderr=subprocess.DEVNULL, timeout=timeout, encoding="utf-8", errors="replace"
    )


def refresh_stats(cwd, stats):
    items = []
    try:
        lines = git(cwd, "status", "--porcelain", "--no-renames", timeout=5).splitlines()
        if not lines:
            items.append(text("✓", "green"))
        untracked = sum(line.startswith("?? ") for line in lines)
        if untracked:
            items.append(text(f"?{untracked}", "cyan"))
        if len(lines) > untracked:
            changes = git(cwd, "diff", "--no-ext-diff", "--no-textconv", "--numstat", "HEAD",
                          timeout=5)
            counts = [line.split("\t", 2) for line in changes.splitlines()]
            for i, sign, color in [(0, "+", "green"), (1, "-", "red")]:
                total = sum(int(c[i]) for c in counts if c[i].isdigit())
                if total:
                    items.append(text(f"{sign}{total}", color))
    except (OSError, subprocess.SubprocessError):
        return
    stats[:] = items


class GitRow:
    def __init__(self):
        self.cwd = None
        self.head = None
        self.ref = None
        self.stats = []
        self.ready = False
        self.pending = False
        self.worker = None

    def read(self, cwd, state):
        changed = cwd != self.cwd
        ready = state == "ready"
        if changed or (ready and not self.ready):
            self.pending = True
        self.ready = ready
        if changed:
            self.cwd = cwd
            self.head = self.ref = None
            self.stats = []

        # Resolve subdirectories and linked worktrees once. Idle polls only read HEAD.
        if self.head is None and self.pending:
            try:
                name = git(cwd, "rev-parse", "--git-path", "HEAD").rstrip("\n")
                self.head = os.path.join(cwd, name)
            except (OSError, subprocess.SubprocessError):
                self.pending = False
                return []
        if not self.head:
            return []
        try:
            with open(self.head, encoding="utf-8", errors="replace") as stream:
                ref = stream.readline().strip()
        except OSError:
            self.head = None
            return []
        if ref != self.ref:
            self.ref = ref
            # A previous scan can only update its old list.
            self.stats = []
        prefix = "ref: refs/heads/"
        branch = ref[len(prefix):] if ref.startswith(prefix) else ref[:7]
        if ready and self.pending and not (self.worker and self.worker.is_alive()):
            self.pending = False
            self.worker = threading.Thread(target=refresh_stats, args=(cwd, self.stats), daemon=True)
            self.worker.start()
        return [text(branch, "status-branch"), *self.stats]


git_row = GitRow()


def render(state):
    thread = state.get("thread", {})
    model = thread.get("model", {})
    fields = [text(model.get("display_name", "Codex"), "magenta")]
    if model.get("reasoning_level"):
        fields.append(text(model["reasoning_level"], "cyan"))
    used = thread.get("usage", {}).get("context", {}).get("used_percentage")
    if used is not None:
        fields.append(bar("ctx", used))
    for limits in state.get("account", {}).get("rate_limits", []):
        if limits["limit_id"] != "codex":
            continue
        for key in ("primary_limit", "secondary_limit"):
            window = limits.get(key)
            if window:
                label = {300: "rate", 10080: "week"}.get(window["window_minutes"])
                if label:
                    fields.append(bar(label, window["used_percent"], window["resets_at"]))
    rows = [row(fields)]
    cwd = thread.get("workspace", {}).get("cwd")
    if cwd:
        home = os.path.expanduser("~")
        path = "~" + cwd[len(home):] if cwd == home or cwd.startswith(home + "/") else cwd
        rows.append(row([text(HOST, "#ffaf00"), "·", text(path, "status-path")]))
        info = git_row.read(cwd, thread.get("agent", {}).get("state", "ready"))
        if info:
            rows.append(row(info))
    return {"type": "col", "props": {"gap": 0}, "children": rows}


def respond(method, params):
    if method == "initialize":
        return {"protocolVersion": "2025-06-18", "capabilities": {"tools": {}, "resources": {}},
                "serverInfo": {"name": "usage-bars", "version": "1.0"}}
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call" and params.get("name") == TOOL["name"]:
        return {"content": [{"type": "text", "text": URI}]}
    if method == "resources/list":
        return {"resources": [{"uri": URI, "name": "footer", "mimeType": "application/json"}]}
    if method == "resources/templates/list":
        return {"resourceTemplates": []}
    if method == "resources/read" and params.get("uri") == URI:
        state = params.get("_meta", {}).get("com.openai/codex-statusline-state", {})
        return {"contents": [{"uri": URI, "mimeType": "application/json",
                              "text": json.dumps(render(state), ensure_ascii=False)}]}
    raise KeyError(method)


if __name__ == "__main__":
    for line in sys.stdin.buffer:
        reply = {"jsonrpc": "2.0", "id": None}
        try:
            request = json.loads(line)
            if "id" not in request:
                continue
            reply["id"] = request["id"]
            reply["result"] = respond(request["method"], request.get("params", {}))
        except json.JSONDecodeError:
            reply["error"] = {"code": -32700, "message": "Parse error"}
        except KeyError:
            reply["error"] = {"code": -32601, "message": "Unknown method or resource"}
        except (TypeError, ValueError, AttributeError):
            reply["error"] = {"code": -32602, "message": "Invalid parameters"}
        print(json.dumps(reply), flush=True)
