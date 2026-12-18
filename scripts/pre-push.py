#!/usr/bin/env python3
"""Run every check before a push. lefthook calls it with the remote's name, and git lists the pushed refs on stdin.

It tests the checkout, so the pushed branch must be checked out without changes. Mutation tests run on the MerryCore
sources that changed since the remote last had the branch, or since the branch left main, and on the sources whose
tests changed. A test covers the sources in the folder of the same path, such as Tests/MerryCoreTests/Features/Carols
for Sources/MerryCore/Features/Carols. A test outside such a folder, such as Support.swift, may cover any source.
"""

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Relative to MerryCore. Each folder of tests covers the folder of sources with the same path.
TESTS = Path("Tests/MerryCoreTests")
SOURCES = Path("Sources/MerryCore")


class PushError(Exception):
    pass


def is_none(commit: str) -> bool:
    """Git names no commit with zeros, for a branch that is new or deleted."""
    return set(commit) == {"0"}


def pushed_branch(lines) -> tuple[str, str] | None:
    """The new and the old commit of the branch the push creates or moves. Tags and deletions need no tests."""
    pushed = []
    for line in lines:
        fields = line.split()
        if len(fields) == 4 and fields[2].startswith("refs/heads/") and not is_none(fields[1]):
            pushed.append((fields[1], fields[3]))
    if len(pushed) > 1:
        raise PushError("The checks test one checkout. Push one branch at a time.")
    return pushed[0] if pushed else None


def core_sources_to_mutate(paths: list[str]) -> list[str] | None:
    """The sources to mutate for the changed paths relative to MerryCore, as mutation-tests.py takes them. None means
    all of them, because a changed test may cover any source."""
    found = set()
    for path in map(Path, paths):
        if path.suffix != ".swift":
            continue
        if path.is_relative_to(SOURCES) and (ROOT / "MerryCore" / path).exists():
            found.add(str(path))
        elif path.is_relative_to(TESTS):
            folder = SOURCES / path.parent.relative_to(TESTS)
            covered = sorted((ROOT / "MerryCore" / folder).glob("*.swift"))
            if folder == SOURCES or not covered:
                return None
            found.update(str(source.relative_to(ROOT / "MerryCore")) for source in covered)
    return sorted(found)


def git(*arguments: str) -> str:
    return subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def known(commit: str) -> bool:
    return subprocess.run(["git", "cat-file", "-e", f"{commit}^{{commit}}"], cwd=ROOT, capture_output=True).returncode == 0


def is_ancestor(old: str, commit: str) -> bool:
    return subprocess.run(["git", "merge-base", "--is-ancestor", old, commit], cwd=ROOT).returncode == 0


def check_checkout(commit: str) -> None:
    if git("rev-parse", "HEAD") != commit:
        raise PushError("The checks test the checkout. Check out the branch you push, or push HEAD.")
    if git("status", "--porcelain"):
        raise PushError("The checkout has changes or untracked files that the push doesn't carry. Commit, stash or remove them first.")


def base(commit: str, old: str, remote: str) -> str | None:
    """Where the new commits start: the remote's commit, or where the branch left main for a new or rebased branch.
    None means unknown."""
    if not is_none(old) and known(old) and is_ancestor(old, commit):
        return old
    main = f"refs/remotes/{remote}/main"
    if not known(main):
        return None
    # A shallow clone, or a history without main in it, has no merge base.
    found = subprocess.run(["git", "merge-base", commit, main], cwd=ROOT, capture_output=True, text=True)
    return found.stdout.strip() if found.returncode == 0 else None


def changed_core_sources(commit: str, start: str | None) -> list[str] | None:
    """The MerryCore sources to mutate. None means all of them, because the start is unknown or a test changed that
    may cover any source."""
    if start is None:
        return None
    # Names end with NUL, so git doesn't quote names such as Café.swift. A deleted test counts too, and so does the old
    # place of a moved one, which git would leave out of a rename.
    names = git("diff", "-z", "--name-only", "--no-renames", "--relative=MerryCore", start, commit)
    return core_sources_to_mutate([name for name in names.split("\0") if name])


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
        branch = pushed_branch(sys.stdin)
        if branch is None:
            return 0
        commit, old = branch
        check_checkout(commit)
        files = changed_core_sources(commit, base(commit, old, sys.argv[1]))
        run("scripts/check.sh")
        if files is None:
            run(sys.executable, "scripts/mutation-tests.py")
        elif files:
            run(sys.executable, "scripts/mutation-tests.py", *files)
        else:
            print("pre-push: no MerryCore source or test changed, so no mutation tests.")
        run(sys.executable, "scripts/e2e-tests.py")
    except subprocess.CalledProcessError as error:
        print(f"pre-push: git {' '.join(error.cmd[1:])} failed: {error.stderr.strip()} Nothing was pushed.", file=sys.stderr)
        return 1
    except PushError as error:
        print(f"pre-push: {error} Nothing was pushed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
