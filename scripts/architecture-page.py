#!/usr/bin/env python3
"""Fail when architecture.html doesn't show the current architecture.md, or the document breaks the shared standard.

The `architecture-docs` skill builds the page and has the check. It belongs to the user and not to this repository, so
only a Mac that has the skill can check. GitHub's Macs don't have it and skip this. No merge depends on them (ADR 0021).
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FOLDER = "docs/architecture"
SKILL = Path.home() / ".claude/skills/architecture-docs"


def main(root: Path = ROOT, skill: Path = SKILL) -> int:
    check, build = skill / "scripts/check.ts", skill / "scripts/build.ts"
    if not check.is_file():
        if os.environ.get("GITHUB_ACTIONS") == "true":
            print("Not checked: architecture.html, because GitHub's Macs don't have the architecture-docs skill.")
            return 0
        print(f"The architecture-docs skill is missing. Install it in {skill}.", file=sys.stderr)
        return 1
    node = shutil.which("node")
    if node is None:
        print("The check of architecture.html needs node. Install it.", file=sys.stderr)
        return 1
    if subprocess.run([node, check, FOLDER], cwd=root).returncode:
        print(
            f"Fix architecture.md, build the page with `node {build} {FOLDER}` and commit both. After a rebase or a"
            " change to the skill, a new build is enough.",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
