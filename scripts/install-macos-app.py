#!/usr/bin/env python3
"""Build the checked-out revision in Release and install it as ~/Applications/Merrylights.app."""

import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
import time

import screen


ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "Merrylights.xcodeproj"
DERIVED_DATA = ROOT / ".build/native-release"
BUILT_APP = DERIVED_DATA / "Build/Products/Release/Merrylights.app"
INSTALLED_APP = Path.home() / "Applications/Merrylights.app"
QUIT_TIMEOUT = 10
BUILD_ERROR_LINES = 20


def output(command: list[str]) -> str:
    return subprocess.run(command, cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def revision() -> str:
    commit = output(["git", "rev-parse", "--short=8", "HEAD"])
    return f"{commit}-dirty" if output(["git", "status", "--porcelain"]) else commit


def build() -> None:
    result = subprocess.run(
        ["xcodebuild", "-project", str(PROJECT), "-scheme", "Merrylights", "-configuration", "Release",
         "-destination", "generic/platform=macOS", "-derivedDataPath", str(DERIVED_DATA),
         "build"],
        cwd=ROOT, capture_output=True, text=True, check=False,
    )
    if result.returncode != 0:
        lines = (result.stdout + result.stderr).splitlines()
        errors = [line for line in lines if "error:" in line] or lines
        raise ValueError("Release build failed:\n" + "\n".join(errors[-BUILD_ERROR_LINES:]))


def bundle_identifier(app: Path) -> str:
    return output(["plutil", "-extract", "CFBundleIdentifier", "raw", "-o", "-", str(app / "Contents/Info.plist")])


def is_running(identifier: str) -> bool:
    return bool(output(["lsappinfo", "find", f"bundleid={identifier}"]))


def quit_app(identifier: str) -> None:
    # Quits every copy with this bundle ID, including a Debug build, because two copies would both claim the menu bar.
    # AppleScript reaches one copy per request, so the loop asks again until none is left. A request can fail while a
    # copy is shutting down, so only the timeout counts as a failure.
    script = f'if application id "{identifier}" is running then tell application id "{identifier}" to quit'
    deadline = time.monotonic() + QUIT_TIMEOUT
    error = ""
    while is_running(identifier):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise ValueError(f"Merrylights did not quit within {QUIT_TIMEOUT} seconds; quit it and try again"
                             + (f"\n{error}" if error else ""))
        try:
            error = subprocess.run(["osascript", "-e", script], capture_output=True, text=True,
                                   timeout=remaining, check=False).stderr.strip()
        except subprocess.TimeoutExpired:
            error = "The quit request did not return; the app may be showing a dialog"
        time.sleep(0.5)


def install(built: Path, installed: Path) -> None:
    # Copies and verifies the new app before touching the installed one, then swaps them with two renames, so a
    # failure leaves either the old or the new app in place.
    installed.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".Merrylights-", dir=installed.parent) as staging:
        staged = Path(staging) / installed.name
        output(["ditto", str(built), str(staged)])
        output(["codesign", "--verify", "--deep", "--strict", str(staged)])
        previous = Path(staging) / "previous.app"
        try:
            if installed.is_symlink() or installed.exists():
                installed.rename(previous)
            staged.rename(installed)
        except BaseException:
            if previous.is_symlink() or previous.exists():
                previous.rename(installed)
            raise


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--no-launch", action="store_true", help="Install without starting the app")
    arguments = parser.parse_args()
    try:
        build_revision = revision()
        build()
        # Quitting every copy would end the end-to-end tests of another checkout.
        with screen.lock("install"):
            quit_app(bundle_identifier(BUILT_APP))
            install(BUILT_APP, INSTALLED_APP)
            if not arguments.no_launch:
                output(["open", str(INSTALLED_APP)])
    except (OSError, ValueError, subprocess.CalledProcessError, screen.ScreenError) as error:
        detail = error.stderr.strip() if isinstance(error, subprocess.CalledProcessError) else ""
        print(f"Install failed: {error}" + (f"\n{detail}" if detail else ""), file=sys.stderr)
        return 1
    print(f"Installed {build_revision} at {INSTALLED_APP}" + ("" if arguments.no_launch else " and launched it"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
