"""Runs checks on the checked-out commit and remembers which commits passed check.sh.

pre-push.py and mac-checks.py run check.sh through this module, and mac-checks.py reports a commit with a record without
running it again. Every worktree of a clone sees the same record."""

from __future__ import annotations

import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class CheckError(Exception):
    pass


def git(*arguments: str) -> str:
    result = subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True)
    if result.returncode:
        raise CheckError(f"git {' '.join(arguments)} failed: {result.stderr.strip()}")
    return result.stdout.removesuffix("\n")


def without_repository_variables(environment: dict[str, str]) -> dict[str, str]:
    """Git points a hook at its repository with variables such as GIT_DIR. Tests that make repositories of their own
    would write into this one with them. Git lists them itself, and keeps others such as GIT_SSH_COMMAND."""
    names = git("rev-parse", "--local-env-vars").split()
    return {name: value for name, value in environment.items() if name not in names}


def require_clean_checkout(commit: str) -> None:
    if git("rev-parse", "HEAD") != commit:
        raise CheckError(f"The checks test the checkout, and it isn't at {commit}. Check out that commit first.")
    if git("status", "--porcelain", "--untracked-files=normal"):
        raise CheckError("The checkout has changes or untracked files that the commit doesn't hold. Commit or remove them first.")


def passes(commit: str, *command: str) -> bool:
    """Whether the command succeeds on the commit. Fails when the checkout holds something else before or after it."""
    require_clean_checkout(commit)
    print(f"Running {' '.join(command)}", flush=True)
    status = subprocess.run(command, cwd=ROOT, env=without_repository_variables(dict(os.environ))).returncode
    try:
        require_clean_checkout(commit)
    except CheckError as error:
        raise CheckError(f"The checkout changed during the checks, so they say nothing about {commit}. {error}") from None
    return status == 0


def record(commit: str) -> Path:
    """An empty file in the git folder that all worktrees share. It exists when the commit passed check.sh."""
    return Path(git("rev-parse", "--path-format=absolute", "--git-common-dir")) / "merrylights-checks" / commit


def passes_check_sh(commit: str) -> bool:
    if not passes(commit, "scripts/check.sh"):
        return False
    path = record(commit)
    path.parent.mkdir(exist_ok=True)
    path.touch()
    return True
