#!/usr/bin/env python3
"""Run every check before a push. lefthook calls it with the remote's name, and git lists the pushed refs on stdin.

It tests the checkout, so the pushed branch must be checked out without changes. Mutation tests run on the MerryCore
sources that changed since the remote last had the branch, or since the branch left main.
"""

import argparse
import importlib.util
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CORE_SOURCES = "MerryCore/Sources/"


class PushError(Exception):
    pass


def load(name: str):
    path = ROOT / "scripts" / name
    spec = importlib.util.spec_from_file_location(path.stem.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def is_none(commit: str) -> bool:
    """Git names no commit with zeros, for a branch that is new or deleted."""
    return set(commit) == {"0"}


def pushed_branches(lines) -> list[tuple[str, str]]:
    """The new and the old commit of each branch the push creates or moves. Tags and deletions need no tests."""
    pushed = []
    for line in lines:
        fields = line.split()
        if len(fields) == 4 and fields[2].startswith("refs/heads/") and not is_none(fields[1]):
            pushed.append((fields[1], fields[3]))
    return pushed


def core_sources(paths: list[str]) -> list[str]:
    """The Swift sources of MerryCore among `paths`, relative to the package, as mutation-tests.py takes them."""
    return [path.removeprefix("MerryCore/") for path in paths if path.startswith(CORE_SOURCES) and path.endswith(".swift")]


def git(*arguments: str) -> str:
    return subprocess.run(["git", *arguments], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def known(commit: str) -> bool:
    return subprocess.run(["git", "cat-file", "-e", f"{commit}^{{commit}}"], cwd=ROOT, capture_output=True).returncode == 0


def commit_to_test(pushed: list[tuple[str, str]]) -> str:
    """The one commit all pushed branches point at, which must be the clean checkout."""
    commits = {new for new, _ in pushed}
    if len(commits) > 1:
        raise PushError("The push moves branches to different commits. Push one branch at a time.")
    commit = commits.pop()
    if git("rev-parse", "HEAD") != commit:
        raise PushError("The checks test the checkout. Check out the branch you push, or push HEAD.")
    if git("status", "--porcelain"):
        raise PushError("The checkout has changes that the push doesn't carry. Commit or stash them first.")
    return commit


def base(commit: str, old: str, remote: str) -> str | None:
    """Where the new commits start: the remote's commit, or for a new branch where it left main. None means unknown."""
    if not is_none(old) and known(old):
        return old
    main = f"refs/remotes/{remote}/main"
    if known(main):
        return git("merge-base", commit, main) or None
    return None


def changed_core_sources(commit: str, starts: list[str | None]) -> list[str] | None:
    """The MerryCore sources to mutate, from every start. None means all of them, because a start is unknown."""
    if None in starts:
        return None
    paths = {path for start in starts for path in git("diff", "--name-only", "--diff-filter=d", start, commit).splitlines()}
    return core_sources(sorted(paths))


def run(*command: str) -> None:
    print(f"pre-push: {' '.join(command)}", flush=True)
    if subprocess.run(command, cwd=ROOT).returncode:
        raise PushError(f"{' '.join(command)} failed.")


def mutation_tests(files: list[str] | None) -> None:
    if files == []:
        print("pre-push: no MerryCore source changed, so no mutation tests.")
        return
    mutations = load("mutation-tests.py")
    if not mutations.MUTER.exists() or mutations.MUTER.stat().st_mtime < mutations.INSTALLER.stat().st_mtime:
        run(sys.executable, "scripts/install-muter.py")
    run(sys.executable, "scripts/mutation-tests.py", *(files or []))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("remote", help="the name git passes the hook, such as origin")
    remote = parser.parse_args().remote
    pushed = pushed_branches(sys.stdin)
    if not pushed:
        return 0
    try:
        commit = commit_to_test(pushed)
        files = changed_core_sources(commit, [base(commit, old, remote) for _, old in pushed])
        run("scripts/check.sh")
        mutation_tests(files)
    except PushError as error:
        print(f"pre-push: {error} Nothing was pushed.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
