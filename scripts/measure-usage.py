#!/usr/bin/env python3
"""Print how much CPU the running app and macOS's window server use, in percent of one core.

The window server puts the screen together, so it pays for part of every frame the app draws. It also works for all
other apps. For a fair comparison, measure with the same windows open and don't touch the Mac meanwhile."""

import argparse
import subprocess
import time

import screen


PROCESSES = ["Merrylights", "WindowServer"]


def output(command: list[str]) -> str:
    return subprocess.run(command, capture_output=True, text=True, check=False).stdout.strip()


def cpu_seconds(process: str) -> float:
    seconds = 0.0
    # "1:02:03.45" is hours, minutes and seconds.
    for part in output(["ps", "-o", "time=", "-p", process]).split(":"):
        seconds = seconds * 60 + float(part)
    return seconds


def measure(seconds: float) -> None:
    # Without -a, pgrep leaves out the processes that started this script.
    ids = {name: output(["pgrep", "-a", "-o", "-x", name]) for name in PROCESSES}
    if missing := [name for name, process in ids.items() if not process]:
        raise SystemExit(f"Not running: {', '.join(missing)}")
    began = time.monotonic()
    before = {name: cpu_seconds(process) for name, process in ids.items()}
    time.sleep(seconds)
    elapsed = time.monotonic() - began
    for name, process in ids.items():
        print(f"{name:14}{100 * (cpu_seconds(process) - before[name]) / elapsed:5.1f}%")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seconds", type=float, default=20)
    # The end-to-end tests of another checkout quit the app and add work of their own.
    try:
        with screen.lock("usage measurement"):
            measure(parser.parse_args().seconds)
    except screen.ScreenError as error:
        raise SystemExit(str(error))


if __name__ == "__main__":
    main()
