# scripted/written by Robert Bopko (github.com/zeroznet) with Boba Bott (GPT-6, OpenAI)

import importlib.util
import pathlib
import subprocess
import threading

source = pathlib.Path(__file__).resolve().parents[1] / "codex/statusline.py"
spec = importlib.util.spec_from_file_location("footer", source)
footer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(footer)
release = threading.Event()
branch = "main"

def git(cwd, command, *args, **kwargs):
    if command == "symbolic-ref":
        return branch
    assert command == "status"
    if not release.wait(2):
        raise subprocess.TimeoutExpired(command, 2)
    return ""

footer.git = git
def row():
    return [item["children"][0] for item in footer.git_info(".")]

assert row() == ["main"]
release.set()
footer.worker.join()
assert row() == ["main", "✓"]
release.clear()
footer.next_scan = 0
assert row() == ["main", "✓"]
footer.worker.join()
assert row() == ["main", "✓"]
branch = "topic"
assert row() == ["topic"]
release.set()
footer.worker.join()
