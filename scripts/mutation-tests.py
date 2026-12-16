#!/usr/bin/env python3
"""Break MerryCore in small ways with Muter and fail when the tests don't notice."""

import argparse
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "MerryCore"
INSTALLER = ROOT / "scripts/install-muter.py"
MUTER = ROOT / ".build/swift-tools/muter"
OUTPUT = ROOT / ".build/mutation-tests"
# Slower than any healthy run of the tests. A mutant that takes longer hangs.
MUTANT_TIMEOUT_SECONDS = 60
# Muter checks a flag at every place it can change, which makes the snow and the synthesizer slow without this.
OPTIMIZED = ["-Xswiftc", "-O", "-Xswiftc", "-assert-config", "-Xswiftc", "Debug"]
# The tests notice a mutant by failing, crashing or hanging.
NOTICED = {"failed", "runtimeError", "timeout"}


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


def run(arguments: list[str], directory: Path, log) -> int:
    """Runs a command and stops everything it started, also after Ctrl-C."""
    environment = {**os.environ, "SWIFT_BACKTRACE": "enable=no"}  # A backtrace per crash would take minutes.
    process = subprocess.Popen(
        arguments, cwd=directory, stdout=log, stderr=subprocess.STDOUT, start_new_session=True, env=environment
    )
    try:
        return process.wait()
    finally:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass  # Nothing is left to stop.


def mutate(files: list[str]) -> dict:
    if not MUTER.exists() or MUTER.stat().st_mtime < INSTALLER.stat().st_mtime:
        raise MutationError("Muter is missing or older than its installer. Run scripts/install-muter.py")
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
        }
        (package / "muter.conf.yml").write_text(json.dumps(configuration))
        command = [str(MUTER), "--skip-update-check", "--skip-coverage", "--format", "json", "--output", str(report)]
        for file in files:
            command += ["--files-to-mutate", file]
        status = run(command, package, log)
    if status or not report.exists():
        raise MutationError("Muter failed, or it found nothing to change in these files")
    return json.loads(report.read_text())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", nargs="*", help="only these, such as Sources/MerryCore/Features/Twinkle/Twinkle.swift")
    files = parser.parse_args().files
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))  # So that a stopped run cleans up too.
    print(f"Testing mutants. This takes minutes. Follow it in {OUTPUT / 'run.log'}", flush=True)
    try:
        report = mutate(files)
        missed = missed_mutants(report)
    except MutationError as error:
        print(f"{error}. See {OUTPUT / 'run.log'}", file=sys.stderr)
        return 1
    mutated = {file["fileName"] for file in report["fileReports"]}
    for file in files:
        if Path(file).name not in mutated:
            print(f"Not tested, because Muter found nothing to change: {file}")
    for mutant in missed:
        print(f"Not noticed: {mutant}", file=sys.stderr)
    if missed:
        return 1
    print("The tests noticed every mutant.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
