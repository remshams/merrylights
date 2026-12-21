#!/usr/bin/env python3
"""Run the end-to-end tests: launch a build of the app and click through it on the real screen.

The build has a bundle identifier of its own, so it never reads or writes the installed app's settings.

They take over the pointer and the keyboard for a minute or two. Another copy of Merrylights on the screen gets in their
way, so the script waits until the others are gone, quits the installed app and starts it again afterwards. It needs a
Mac where Xcode may control the screen, as macOS asks the first time.
"""

import contextlib
import os
import platform
import re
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
# The bundle identifier of the DebugEndToEnd build. macOS keeps its window frames in this domain.
TESTED_DOMAIN = "dev.remshams.merrylights.e2e"
# Where `Merrylights --isolated <name>` keeps its settings and files.
ISOLATED_DOMAINS = f"{TESTED_DOMAIN}.isolated."
ISOLATED_FOLDER = Path.home() / "Library/Application Support/Merrylights Isolated"
PREFERENCES = Path.home() / "Library/Preferences"
WALLPAPER_LOOK = Path.home() / f"Library/Application Support/Merrylights/Wallpaper/Look {TESTED_DOMAIN}.wallpaper.json"
QUIT_SECONDS = 10
# Bringing the wallpaper back restarts a process of macOS, up to `WallpaperSwap.attempts` times.
GUARD_SECONDS = 20
# A Mac where Xcode may not control the screen can wait for an answer forever.
TEST_SECONDS = 15 * 60


def other_copies() -> list[tuple[int, str]]:
    """The copies of the app on the screen apart from the installed one."""
    return [copy for copy in screen.running_copies() if not screen.is_installed(copy[1])]


def wait_for_a_free_screen(deadline: float) -> None:
    while others := other_copies():
        if time.monotonic() >= deadline:
            listed = "\n".join(f"    {pid} {command}" for pid, command in others)
            raise screen.ScreenError(f"Other copies of Merrylights are still on the screen:\n{listed}")
        time.sleep(screen.POLL_SECONDS)


def installed_copies() -> list[int]:
    return [pid for pid, command in screen.running_copies() if screen.is_installed(command)]


def quit_installed_app() -> None:
    for pid in installed_copies():
        with contextlib.suppress(ProcessLookupError):
            os.kill(pid, signal.SIGTERM)
    deadline = time.monotonic() + QUIT_SECONDS
    while installed_copies():
        if time.monotonic() >= deadline:
            raise screen.ScreenError("The installed Merrylights did not quit")
        time.sleep(0.5)
    screen.wait_for_guards(GUARD_SECONDS)


def run_tests() -> bool:
    shutil.rmtree(RESULTS, ignore_errors=True)
    LOG.parent.mkdir(parents=True, exist_ok=True)
    command = [
        "xcodebuild", "-project", "Merrylights.xcodeproj", "-scheme", "MerrylightsUITests",
        "-configuration", "DebugEndToEnd", "-destination", f"platform=macOS,arch={platform.machine()}",
        "-derivedDataPath", ".build/xcode", "-resultBundlePath", str(RESULTS), "test",
    ]
    with open(LOG, "w") as log:
        try:
            succeeded = subprocess.run(
                command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT, timeout=TEST_SECONDS).returncode == 0
        except subprocess.TimeoutExpired:
            print(f"The tests took longer than {TEST_SECONDS // 60} minutes and were stopped.")
            succeeded = False
    lines = LOG.read_text().splitlines()
    for line in lines:
        if "error: -[" in line or line.startswith("Test Case") and "failed" in line:
            print(line)
    summary = next((line.strip() for line in reversed(lines) if "Executed" in line), "The tests didn't run.")
    print(summary)
    executed = re.search(r"Executed (\d+) test", summary)
    return succeeded and executed is not None and int(executed.group(1)) > 0


def save_pictures() -> None:
    """The screenshots the tests took, for a look at what went wrong."""
    shutil.rmtree(PICTURES, ignore_errors=True)
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", str(RESULTS), "--output-path", str(PICTURES)],
        capture_output=True, check=False,
    )


def clean_up() -> None:
    """Deletes the settings and files of the tested build. Deleting a domain empties it but leaves its file."""
    for settings in [PREFERENCES / f"{TESTED_DOMAIN}.plist", *PREFERENCES.glob(f"{ISOLATED_DOMAINS}*.plist")]:
        subprocess.run(["defaults", "delete", settings.stem], capture_output=True, check=False)
        settings.unlink(missing_ok=True)
    shutil.rmtree(ISOLATED_FOLDER, ignore_errors=True)
    WALLPAPER_LOOK.unlink(missing_ok=True)


def tested_copies() -> list[int]:
    """What a stopped test run left on the screen. The other copies went before the tests started."""
    return [pid for pid, command in other_copies() if " --isolated " in command]


def stop_tested_copies() -> None:
    """Quits the tested copies and waits until they are gone, so they write no settings after the clean-up."""
    deadline = time.monotonic() + QUIT_SECONDS
    while pids := tested_copies():
        late = time.monotonic() >= deadline
        for pid in pids:
            with contextlib.suppress(ProcessLookupError):
                os.kill(pid, signal.SIGKILL if late else signal.SIGTERM)
        time.sleep(0.5)
    screen.wait_for_guards(GUARD_SECONDS)


def stop(signal_number: int, _frame) -> None:
    """Ends the script through its clean-up when the hook is stopped."""
    sys.exit(128 + signal_number)


def main() -> int:
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGHUP, stop)
    deadline = time.monotonic() + screen.WAIT_SECONDS
    try:
        with screen.lock("end-to-end tests"):
            wait_for_a_free_screen(deadline)
            was_running = bool(installed_copies())
            try:
                quit_installed_app()
                try:
                    passed = run_tests()
                finally:
                    try:
                        stop_tested_copies()
                    finally:
                        clean_up()
            finally:
                # An app that didn't quit would only open its window.
                if was_running and not installed_copies():
                    subprocess.run(["open", str(screen.INSTALLED_APP)], check=False)
    except screen.ScreenError as error:
        print(f"The end-to-end tests stopped. {error}", file=sys.stderr)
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
