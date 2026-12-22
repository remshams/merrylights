"""The one screen of the Mac, which every checkout and every project on it shares.

The end-to-end tests click, drag and take pictures of the screen, so another copy of Merrylights on it gets in their
way. Scripts that show the app or measure it take `lock()` first, so they take turns."""

from __future__ import annotations

import contextlib
import fcntl
import os
import subprocess
import time
from pathlib import Path

# Belongs to no project. Time Tracker's UI tests take the same lock, so the path must stay the same in both.
LOCK = Path.home() / "Library/Caches/agent-screen/screen.lock"
INSTALLED_APP = Path.home() / "Applications/Merrylights.app"
EXECUTABLE = "Merrylights.app/Contents/MacOS/Merrylights"
# A copy started with one of these draws pictures off the screen and quits.
OFF_SCREEN = ("--snapshots", "--film", "--icon")
WAIT_SECONDS = 600
POLL_SECONDS = 5


class ScreenError(Exception):
    pass


@contextlib.contextmanager
def lock(purpose: str, wait: float = WAIT_SECONDS, path: Path = LOCK):
    """Holds the screen until the block ends. Waits up to `wait` seconds for another script to let go of it."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "a+") as file:
        deadline = time.monotonic() + wait
        while True:
            try:
                fcntl.flock(file, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    file.seek(0)
                    raise ScreenError(f"The screen is still taken after {wait:.0f} seconds: {file.read().strip()}")
                time.sleep(POLL_SECONDS)
        file.seek(0)
        file.truncate()
        file.write(f"{purpose}, process {os.getpid()}, in {Path.cwd()}\n")
        file.flush()
        try:
            yield
        finally:
            file.seek(0)
            file.truncate()
            fcntl.flock(file, fcntl.LOCK_UN)


def copies(listing: str) -> list[tuple[int, str]]:
    """The process ID and command line of each copy of Merrylights on the screen, from `ps -xo pid=,args=`."""
    found = []
    for line in listing.splitlines():
        pid, _, command = line.strip().partition(" ")
        # The app's own path comes first. A command that only names it, such as `tail` or `lldb`, isn't a copy.
        path, executable, _ = command.strip().partition(EXECUTABLE)
        is_app = executable and path.startswith("/") and " /" not in path
        if is_app and not any(f" {flag}" in command for flag in OFF_SCREEN) and pid.isdigit():
            found.append((int(pid), command.strip()))
    return found


def running_copies() -> list[tuple[int, str]]:
    listing = subprocess.run(["ps", "-xo", "pid=,args="], capture_output=True, text=True, check=True).stdout
    return copies(listing)


def is_installed(command: str) -> bool:
    return command.startswith(str(INSTALLED_APP / "Contents/MacOS/Merrylights"))
