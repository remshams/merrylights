"""The one screen of the Mac, which every checkout on it shares.

The end-to-end tests click, drag and take pictures of the screen, so another copy of Merrylights on it gets in their
way. Scripts that show the app or measure it take `lock()` first, so they take turns."""

from __future__ import annotations

import contextlib
import fcntl
import os
import subprocess
import time
from pathlib import Path

LOCK = Path.home() / "Library/Caches/dev.remshams.merrylights/screen.lock"
INSTALLED_APP = Path.home() / "Applications/Merrylights.app"
EXECUTABLE = "Merrylights.app/Contents/MacOS/Merrylights"
# Starts the process that restores the wallpaper, see `WallpaperGuard`.
GUARD = "--guard-wallpaper"
# A copy started with one of these shows nothing on the screen: it draws pictures and quits, or restores the wallpaper.
OFF_SCREEN = ("--snapshots", "--film", "--icon", GUARD)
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


def merrylights(listing: str) -> list[tuple[int, str]]:
    """The process ID and command line of each Merrylights, from `ps -xo pid=,args=`."""
    found = []
    for line in listing.splitlines():
        pid, _, command = line.strip().partition(" ")
        # The app's own path comes first. A command that only names it, such as `tail` or `lldb`, isn't a copy.
        path, executable, _ = command.strip().partition(EXECUTABLE)
        is_app = executable and path.startswith("/") and " /" not in path
        if is_app and pid.isdigit():
            found.append((int(pid), command.strip()))
    return found


def copies(listing: str) -> list[tuple[int, str]]:
    """The copies of Merrylights on the screen."""
    return [copy for copy in merrylights(listing) if not any(f" {flag}" in copy[1] for flag in OFF_SCREEN)]


def guards(listing: str) -> list[int]:
    """The processes that bring the user's wallpaper back once their app is gone."""
    return [pid for pid, command in merrylights(listing) if f" {GUARD}" in command]


def processes() -> str:
    return subprocess.run(["ps", "-xo", "pid=,args="], capture_output=True, text=True, check=True).stdout


def running_copies() -> list[tuple[int, str]]:
    return copies(processes())


def wait_for_guards(seconds: float) -> None:
    """Waits until the user's wallpaper is back after the app quit."""
    deadline = time.monotonic() + seconds
    while guards(processes()):
        if time.monotonic() >= deadline:
            raise ScreenError("A guard of the night wallpaper is still running, so the wallpaper may not be back")
        time.sleep(0.5)


def is_installed(command: str) -> bool:
    return command.startswith(str(INSTALLED_APP / "Contents/MacOS/Merrylights"))
