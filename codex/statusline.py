#!/usr/bin/env python3
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6, OpenAI)

import getpass
import json
import os
import socket
import subprocess
import sys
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


# Codex polls even when idle. Avoid a working-tree scan on every redraw.
git_cache = (None, 0, [])


def git_info(cwd):
    global git_cache
    directory, expires, items = git_cache
    if directory == cwd and time.monotonic() < expires:
        return items

    def git(*args):
        return subprocess.check_output(
            ["git", "--no-optional-locks", *args], cwd=cwd,
            stderr=subprocess.DEVNULL, timeout=1, encoding="utf-8", errors="replace"
        )

    items = []
    try:
        lines = git("status", "--porcelain", "--branch", "--no-renames").splitlines()
        branch = lines[0][3:].split("...")[0]
        if branch.startswith("HEAD "):
            branch = git("rev-parse", "--short", "HEAD").strip()
        items.append(text(branch, "status-branch"))
        if len(lines) == 1:
            items.append(text("✓", "green"))
        else:
            untracked = sum(line.startswith("?? ") for line in lines[1:])
            if untracked:
                items.append(text(f"?{untracked}", "cyan"))
            if len(lines) > untracked + 1:
                changes = git("diff", "--no-ext-diff", "--no-textconv", "--numstat", "HEAD")
                counts = [line.split("\t", 2) for line in changes.splitlines()]
                for i, sign, color in [(0, "+", "green"), (1, "-", "red")]:
                    total = sum(int(c[i]) for c in counts if c[i].isdigit())
                    if total:
                        items.append(text(f"{sign}{total}", color))
    except (OSError, subprocess.SubprocessError):
        pass
    git_cache = (cwd, time.monotonic() + 5, items)
    return items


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
        info = git_info(cwd)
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
