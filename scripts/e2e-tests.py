#!/usr/bin/env python3
"""Run the end-to-end tests: launch the Debug build of the app and click through it on the real screen.

They take over the pointer and the keyboard for a minute or two. Another copy of Merrylights on the screen gets in their
way, so the script waits until the others are gone, quits the installed app and starts it again afterwards. It needs a
Mac where Xcode may control the screen, as macOS asks the first time.
"""

import os
import shutil
import signal
import subprocess
import sys
import time
from pathlib import Path

import screen

ROOT = Path(__file__).resolve().parents[1]
LOG = ROOT / ".build/e2e-tests.log"
RESULTS = ROOT / ".build/e2e-tests.xcresult"
PICTURES = ROOT / ".build/e2e-tests"
# Where `Merrylights --isolated <name>` keeps its settings and files.
ISOLATED_DOMAINS = "dev.remshams.merrylights.isolated."
ISOLATED_FOLDER = Path.home() / "Library/Application Support/Merrylights Isolated"
QUIT_SECONDS = 10


def other_copies() -> list[tuple[int, str]]:
    """The copies of the app on the screen apart from the installed one."""
    return [copy for copy in screen.running_copies() if not screen.is_installed(copy[1])]


def wait_for_a_free_screen() -> None:
    deadline = time.monotonic() + screen.WAIT_SECONDS
    while others := other_copies():
        if time.monotonic() >= deadline:
            listed = "\n".join(f"    {pid} {command}" for pid, command in others)
            raise screen.ScreenError(f"Other copies of Merrylights are still on the screen:\n{listed}")
        time.sleep(screen.POLL_SECONDS)


def quit_installed_app() -> bool:
    """Quits the installed app. Returns true when it ran."""
    installed = [pid for pid, command in screen.running_copies() if screen.is_installed(command)]
    for pid in installed:
        os.kill(pid, signal.SIGTERM)
    deadline = time.monotonic() + QUIT_SECONDS
    while any(screen.is_installed(command) for _, command in screen.running_copies()):
        if time.monotonic() >= deadline:
            raise screen.ScreenError("The installed Merrylights did not quit")
        time.sleep(0.5)
    return bool(installed)


def run_tests() -> bool:
    shutil.rmtree(RESULTS, ignore_errors=True)
    LOG.parent.mkdir(parents=True, exist_ok=True)
    command = [
        "xcodebuild", "-project", "Merrylights.xcodeproj", "-scheme", "MerrylightsUITests", "-configuration", "Debug",
        "-destination", "platform=macOS,arch=arm64", "-derivedDataPath", ".build/xcode", "-resultBundlePath",
        str(RESULTS), "test",
    ]
    with open(LOG, "w") as log:
        passed = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT).returncode == 0
    lines = LOG.read_text().splitlines()
    for line in lines:
        if "error: -[" in line or line.startswith("Test Case") and "failed" in line:
            print(line)
    print(next((line.strip() for line in reversed(lines) if "Executed" in line), "The tests didn't run."))
    return passed


def save_pictures() -> None:
    """The screenshots the tests took, for a look at what went wrong."""
    shutil.rmtree(PICTURES, ignore_errors=True)
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", str(RESULTS), "--output-path", str(PICTURES)],
        capture_output=True, check=False,
    )


def clean_up() -> None:
    defaults = subprocess.run(["defaults", "domains"], capture_output=True, text=True, check=False).stdout
    for domain in (name.strip() for name in defaults.split(",")):
        if domain.startswith(ISOLATED_DOMAINS):
            subprocess.run(["defaults", "delete", domain], capture_output=True, check=False)
    shutil.rmtree(ISOLATED_FOLDER, ignore_errors=True)


def main() -> int:
    try:
        with screen.lock("end-to-end tests"):
            wait_for_a_free_screen()
            was_running = quit_installed_app()
            try:
                passed = run_tests()
            finally:
                clean_up()
                if was_running:
                    subprocess.run(["open", str(screen.INSTALLED_APP)], check=False)
    except screen.ScreenError as error:
        print(f"The end-to-end tests didn't run. {error}", file=sys.stderr)
        return 1
    if passed:
        return 0
    save_pictures()
    print(f"The end-to-end tests failed. {LOG} has everything, and {PICTURES} the screenshots.", file=sys.stderr)
    if other_copies():
        print("Another copy of Merrylights is on the screen now and may have got in the way.", file=sys.stderr)
    print(
        "On a Mac that never ran them, macOS first asks whether Xcode may control the screen. Allow it and run again.",
        file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
