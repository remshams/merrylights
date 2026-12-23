# 0008: check every push with git hooks

## Status

Partly replaced by [0010](0010-mutate-the-sources-whose-tests-changed.md), [0020](0020-run-the-slow-tests-on-github-at-night.md) and [0021](0021-report-the-checks-from-a-mac-of-our-own.md)

## Date

2026-12-17

## Context

The code is on GitHub, and changes reach `main` through pull requests. There is no CI, because the tests need a Mac with Xcode and a screen. `scripts/check.sh` and the mutation tests ran only when someone remembered to run them. [ADR 0007](0007-test-the-tests-with-mutants.md) left the mutation tests to be run by hand. A pull request merged on GitHub moves `main` on the server, so no local hook sees that merge.

## Decision

- lefthook installs the git hooks from `lefthook.yml`. It is a single binary from Homebrew and needs no Node or Python packages. Each clone runs `lefthook install` once. Git never installs hooks by itself.
- A commit runs `scripts/lint.sh` on its staged Swift files, which checks the format and the lint rules, and the folder dependency check on the whole repository. It never changes a file. `scripts/check.sh` runs the same `lint.sh` on every file.
- Every push of a branch runs `scripts/pre-push.py`. It runs `scripts/check.sh` and `scripts/mutation-tests.py` with the MerryCore sources that changed since the remote last had the branch, or since the branch left `main`. When that start is unknown, it mutates the whole package.
- The hook tests the checkout. The pushed branch must be checked out, and the checkout must have no changes or untracked files. A push moves one branch at a time.
- After a rebase the remote's commit is no ancestor, so the hook mutates what changed since the branch left `main`. When it has given files and Muter finds nothing to change in them, the push goes on.

## Consequences

- The head of each pull request has passed every check that runs on a Mac. A pull request merged without a rebase onto `main` gets a merge commit that nobody tested.
- A push takes minutes. If that gets too slow, the full checks can move to pushes of `main` only.
- `git push --no-verify` and `LEFTHOOK=0` skip the hooks, and a clone without `lefthook install` has none. Nothing on GitHub can tell.
- The commit hook checks the files in the working tree. For a file that is only partly staged, it sees more than the commit holds.
- A push that changes only tests of `MerryCore` mutates nothing. Mutating the whole package would take about 20 minutes, so the tests' sources get mutated by hand.
- The tests of the scripts run at a push, not at a commit.
- `scripts/measure-usage.py` and the snapshots still run by hand, because they need a person to judge the result.
