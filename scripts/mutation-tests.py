#!/usr/bin/env python3
"""Break MerryCore in small ways with Muter and fail when the tests don't notice."""

import argparse
import contextlib
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "MerryCore"
INSTALLER = ROOT / "scripts/install-muter.py"
MUTER = ROOT / ".build/swift-tools/muter"
OUTPUT = ROOT / ".build/mutation-tests"
# Slower than any healthy run of the tests. A mutant that takes longer hangs.
MUTANT_TIMEOUT_SECONDS = 60
# Each one runs the tests in its own copy of the package. More would slow down whoever works on the Mac meanwhile.
WORKERS = 4
# Named here so that an update of Muter adds no new kinds. SwapRangeOperator makes code that doesn't compile.
OPERATORS = ["RelationalOperatorReplacement", "RemoveSideEffects", "ChangeLogicalConnector", "SwapTernary"]
# Muter checks a flag at every place it can change, which makes the snow and the synthesizer slow without this.
OPTIMIZED = ["-Xswiftc", "-O", "-Xswiftc", "-assert-config", "-Xswiftc", "Debug"]
# The tests notice a mutant by failing, crashing or hanging.
NOTICED = {"failed", "runtimeError", "timeout"}
# What Muter says when the files hold nothing it can change, such as a file of carols with no comparison in it.
NOTHING_TO_CHANGE = "wasn't able to discover any code it could mutation test"


class MutationError(Exception):
    pass


def missed_mutants(report: dict) -> list[str]:
    """The mutants that no test noticed, as `file:line operator outcome`."""
    mutants = [(file["fileName"], mutant) for file in report["fileReports"] for mutant in file["appliedOperators"]]
    if not mutants:
        raise MutationError("Muter changed nothing, so this run says nothing about the tests")
    outcomes = Counter(mutant["testSuiteOutcome"] for _, mutant in mutants)
    print(f"{len(mutants)} mutants: " + ", ".join(f"{count} {outcome}" for outcome, count in sorted(outcomes.items())))
    return [
        f"{name}:{mutant['mutationPoint']['position']['line']} {mutant['mutationPoint']['mutationOperatorId']}"
        f" {mutant['testSuiteOutcome']}"
        for name, mutant in mutants
        if mutant["testSuiteOutcome"] not in NOTICED
    ]


def descendants(root: int) -> list[int]:
    """The process and everything it started, parents first."""
    children = defaultdict(list)
    for line in subprocess.check_output(["ps", "-axo", "pid=,ppid="], text=True).splitlines():
        pid, parent = map(int, line.split())
        children[parent].append(pid)
    found = [root]
    for pid in found:
        found += children[pid]
    return found


def is_running(pid: int) -> bool:
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    return True


def stop(process: subprocess.Popen) -> None:
    """Stops a command with everything it started. Swift's tests run in process groups of their own."""
    processes = descendants(process.pid)
    for pid in processes:
        with contextlib.suppress(ProcessLookupError):
            os.kill(pid, signal.SIGKILL)
    process.wait()
    # They could still write to the folder that gets deleted next.
    deadline = time.monotonic() + 5
    while any(map(is_running, processes)) and time.monotonic() < deadline:
        time.sleep(0.1)


def run(arguments: list[str], directory: Path, log) -> int:
    environment = {**os.environ, "SWIFT_BACKTRACE": "enable=no"}  # A backtrace per crash would take minutes.
    process = subprocess.Popen(
        arguments, cwd=directory, stdout=log, stderr=subprocess.STDOUT, start_new_session=True, env=environment
    )
    try:
        return process.wait()
    except BaseException:  # Ctrl-C, or the exit that SIGTERM causes.
        stop(process)
        raise


def found_nothing(files: list[str], log: str) -> bool:
    """True when Muter had nothing to change in the given files. A run of the whole package must find something."""
    return bool(files) and NOTHING_TO_CHANGE in log


def mutate(files: list[str]) -> dict | None:
    """Muter's report, or None when the given files hold nothing to change."""
    if not MUTER.exists() or MUTER.stat().st_mtime < INSTALLER.stat().st_mtime:
        print("Muter is missing or older than its installer. Building it first.", flush=True)
        if subprocess.run([sys.executable, str(INSTALLER)]).returncode:
            raise MutationError("Building Muter failed.")
    for file in files:
        if not (PACKAGE / file).is_file():
            raise MutationError(f"No such file in MerryCore: {file}")
    shutil.rmtree(OUTPUT, ignore_errors=True)
    OUTPUT.mkdir(parents=True)
    report = OUTPUT / "report.json"
    with tempfile.TemporaryDirectory(prefix="merrylights-mutants-") as directory, (OUTPUT / "run.log").open("w") as log:
        # Muter writes its copy next to the package, so it gets one outside the repository.
        package = Path(directory).resolve() / "MerryCore"
        shutil.copytree(PACKAGE, package, ignore=shutil.ignore_patterns(".build", ".swiftpm"))
        configuration = {
            "executable": shutil.which("swift"),
            "arguments": ["test", "--no-parallel", *OPTIMIZED],
            "exclude": ["/Tests/", "/Package.swift"],
            "mutationTestTimeout": MUTANT_TIMEOUT_SECONDS,
            "mutationTestWorkers": WORKERS,
        }
        (package / "muter.conf.yml").write_text(json.dumps(configuration))
        command = [str(MUTER), "--skip-update-check", "--skip-coverage", "--format", "json", "--output", str(report)]
        command += ["--operators", *OPERATORS]
        for file in files:
            command += ["--files-to-mutate", file]
        status = run(command, package, log)
    if status and found_nothing(files, (OUTPUT / "run.log").read_text(errors="replace")):
        return None
    if status or not report.exists():
        raise MutationError(f"Muter failed, or it found nothing to change in these files. See {OUTPUT / 'run.log'}")
    return json.loads(report.read_text())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="*", help="only these, such as Sources/MerryCore/Features/Twinkle/Twinkle.swift")
    files = parser.parse_args().files
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))  # So that a stopped run cleans up too.
    print(f"Testing mutants. This takes minutes. Follow it in {OUTPUT / 'run.log'}", flush=True)
    try:
        report = mutate(files)
        if report is None:
            print(f"Not tested, because Muter found nothing to change: {' '.join(files)}")
            return 0
        missed = missed_mutants(report)
    except MutationError as error:
        print(error, file=sys.stderr)
        return 1
    mutated = {file["fileName"] for file in report["fileReports"]}
    for file in files:
        if Path(file).name not in mutated:
            print(f"Not tested, because Muter found nothing to change: {file}")
    for mutant in missed:
        print(f"Not noticed: {mutant}", file=sys.stderr)
    if missed:
        print(
            "Add an edge case or a test that fails for each, but don't try another seed. If no input can show the"
            " difference, make the code simpler.",
            file=sys.stderr)
        return 1
    print("The tests noticed every mutant.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
