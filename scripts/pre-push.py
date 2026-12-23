#!/usr/bin/env python3
"""Run check.sh before a push and record the commit when it passes. git lists the pushed refs on stdin.

It tests the checkout, so the pushed branch must be checked out without changes. mac-checks.py reports the recorded
commit to GitHub after the push. The mutation tests and the end-to-end tests take too long for a push. GitHub runs them
every night.
"""

import sys

from checked_commit import CheckError, passes_check_sh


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
        raise CheckError("The checks test one checkout. Push one branch at a time.")
    return pushed[0] if pushed else None


def main() -> int:
    try:
        commit = pushed_commit(sys.stdin)
        if commit and not passes_check_sh(commit):
            raise CheckError("scripts/check.sh failed.")
    except CheckError as error:
        print(f"pre-push: {error} Nothing was pushed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
