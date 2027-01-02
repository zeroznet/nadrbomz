#!/usr/bin/env python3
# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6)
# Check that the Codex footer keeps its Git row while a scan runs in the background.

import importlib.util
import pathlib
import subprocess
import tempfile
import threading

source = pathlib.Path(__file__).resolve().parents[1] / "codex/statusline.py"
spec = importlib.util.spec_from_file_location("footer", source)
footer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(footer)
release = threading.Event()
calls = []


def git(cwd, command, *args, **kwargs):
    calls.append(command)
    if command == "rev-parse":
        return "HEAD"
    assert command == "status"
    if not release.wait(2):
        raise subprocess.TimeoutExpired(command, 2)
    return ""


def row(state):
    thread = {"workspace": {"cwd": cwd}, "agent": {"state": state}}
    items = footer.render({"thread": thread})["children"][-1]["children"]
    return [item["children"][0] for item in items]


footer.git = git
with tempfile.TemporaryDirectory() as cwd:
    head = pathlib.Path(cwd) / "HEAD"
    head.write_text("ref: refs/heads/main\n")
    assert row("starting") == ["main"]
    assert row("ready") == ["main"]
    release.set()
    footer.git_row.worker.join()
    for _ in range(100):
        assert row("ready") == ["main", "✓"]
    for state in ("thinking", "working", "waiting", "working"):
        assert row(state) == ["main", "✓"]
    assert calls == ["rev-parse", "status"]

    release.clear()
    assert row("ready") == ["main", "✓"]
    footer.git_row.worker.join()
    assert row("ready") == ["main", "✓"]
    head.write_text("ref: refs/heads/topic\n")
    assert row("ready") == ["topic"]
    assert calls == ["rev-parse", "status", "status"]
