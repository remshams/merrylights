#!/usr/bin/env python3
"""Run check.sh before a push. git lists the pushed refs on stdin.

It tests the checkout, so the pushed branch must be checked out without changes. The mutation tests and the end-to-end
tests take too long for a push. GitHub runs them every night.
"""

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class PushError(Exception):
    pass


def is_none(commit: str) -> bool:
    """Git names no commit with zeros, for a branch that is new or deleted."""
    return set(commit) == {"0"}


def pushed_commit(lines) -> str | None:
    """The new commit of the branch the push creates or moves. Tags and deletions need no tests."""
    pushed = []
    for line in lines:
        fields = line.split()
        if len(fields) == 4 and fields[2].startswith("refs/heads/") and not is_none(fields[1]):
            pushed.append(fields[1])
    if len(pushed) > 1:
        raise PushError("The checks test one checkout. Push one branch at a time.")
    return pushed[0] if pushed else None


def git(*arguments: str) -> str:
    return subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def check_checkout(commit: str) -> None:
    if git("rev-parse", "HEAD") != commit:
        raise PushError("The checks test the checkout. Check out the branch you push, or push HEAD.")
    if git("status", "--porcelain"):
        raise PushError("The checkout has changes or untracked files that the push doesn't carry. Commit, stash or remove them first.")


def without_repository_variables(environment: dict[str, str]) -> dict[str, str]:
    """Git points a hook at its repository with variables such as GIT_DIR. Tests that make repositories of their own
    would write into this one with them. Git lists them itself, and keeps others such as GIT_SSH_COMMAND."""
    names = subprocess.run(["git", "rev-parse", "--local-env-vars"], capture_output=True, text=True, check=True).stdout
    return {name: value for name, value in environment.items() if name not in names.split()}


def run(*command: str) -> None:
    print(f"pre-push: {' '.join(command)}", flush=True)
    if subprocess.run(command, cwd=ROOT, env=without_repository_variables(dict(os.environ))).returncode:
        raise PushError(f"{' '.join(command)} failed.")


def main() -> int:
    try:
        commit = pushed_commit(sys.stdin)
        if commit is None:
            return 0
        check_checkout(commit)
        run("scripts/check.sh")
    except subprocess.CalledProcessError as error:
        print(f"pre-push: git {' '.join(error.cmd[1:])} failed: {error.stderr.strip()} Nothing was pushed.", file=sys.stderr)
        return 1
    except PushError as error:
        print(f"pre-push: {error} Nothing was pushed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
