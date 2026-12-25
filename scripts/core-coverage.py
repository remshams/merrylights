#!/usr/bin/env python3
"""Run the tests of MerryCore and fail when they leave too many lines unused."""

import json
import subprocess
import sys
from pathlib import Path

PACKAGE = Path(__file__).resolve().parents[1] / "MerryCore"
MINIMUM_PERCENT = 95
SWIFT_TEST = ["swift", "test", "--package-path", str(PACKAGE)]


def line_coverage(report: dict, sources: Path) -> dict[str, tuple[int, int]]:
    """The covered and all executable lines of each source file. Leaves out the tests themselves."""
    files = {}
    for file in report["data"][0]["files"]:
        path = Path(file["filename"])
        if path.is_relative_to(sources):
            lines = file["summary"]["lines"]
            files[str(path.relative_to(sources))] = (lines["covered"], lines["count"])
    return files


def percent(files: dict[str, tuple[int, int]]) -> float:
    count = sum(count for _, count in files.values())
    if not count:
        sys.exit("The coverage report has no lines of MerryCore")
    return 100 * sum(covered for covered, _ in files.values()) / count


def main() -> int:
    tests = subprocess.run([*SWIFT_TEST, "--quiet", "--enable-code-coverage"])
    if tests.returncode:
        return tests.returncode
    report = subprocess.check_output([*SWIFT_TEST, "--show-codecov-path"], text=True).strip()
    files = line_coverage(json.loads(Path(report).read_text()), PACKAGE / "Sources")
    total = percent(files)
    print(f"The tests cover {total:.1f}% of MerryCore's lines. The minimum is {MINIMUM_PERCENT}%.")
    if total >= MINIMUM_PERCENT:
        return 0
    for name, (covered, count) in sorted(files.items(), key=lambda file: file[1][0] - file[1][1])[:5]:
        print(f"{name}: {count - covered} of {count} lines not covered", file=sys.stderr)
    print("Test these lines, or delete the ones that nothing needs.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
