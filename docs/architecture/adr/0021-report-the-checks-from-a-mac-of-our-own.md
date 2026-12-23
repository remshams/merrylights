# 0021: report the checks from a Mac of our own

## Status

Proposed

## Date

2026-12-23

## Context

[ADR 0020](0020-run-the-slow-tests-on-github-at-night.md) let GitHub run `check.sh` for each pull request and on `main`. GitHub is short of Macs. On 22 and 23 December it dropped 25 of 47 Mac jobs of this repository after about 15 minutes, because no Mac took them. It doesn't expect more Macs before January or February. A pull request then waits for a check that already passed in the pre-push hook on the Mac that agents use ([ADR 0008](0008-check-every-push-with-git-hooks.md)).

A runner of our own on that Mac would take GitHub's jobs. The repository is public, and a pull request from a stranger could then run code on a Mac that holds logins and other projects.

## Decision

- `checks.yml` no longer runs for pull requests or on `main`. Somebody can still start it for a branch.
- The pre-push hook runs `check.sh` as before. When it passes, the hook records the commit in the folder `merrylights-checks` of the clone's git folder. All worktrees share that folder, and git tracks nothing in it.
- `scripts/mac-checks.py` posts the commit status `Mac checks` for the checked-out commit. It only reports a commit that has a record. Otherwise it runs `check.sh` and posts what came out. The checkout must be clean and at the same commit before and after the run, or the script posts nothing.
- A branch that changes only the README and the images it shows gets the status after `doc-references.py`, on any machine. Nothing else in `check.sh` reads these files. Every other path needs `check.sh`, even when it looks harmless.
- The branch protection of `main` requires `Mac checks` on a branch that is up to date with `main`. A merge then adds no combination of changes that nobody tested, so `main` needs no run of its own.
- Nobody runs a contributor's code on the Mac before somebody has read it. The Mac only sends results to GitHub and takes no jobs from it.

The nightly tests stay on GitHub as ADR 0020 describes.

## Consequences

- GitHub trusts whoever posts the status. Anybody with write access can post a pass without running anything, and so can an agent that uses the login on one of our machines. An empty file in `merrylights-checks` has the same effect. The status guards against forgetting the checks, not against cheating.
- No clean machine tests a pull request anymore. A tool, a setting or a build product that only our Mac has can hide a mistake. The nightly tests build the app on GitHub, but they don't run `check.sh`. `gh workflow run checks.yml --ref <branch>` does, when GitHub has a Mac.
- Each merge makes the other open pull requests out of date. Each of them needs a rebase, another run of `check.sh` and a new status before it can merge.
- Nothing merges while no Mac of ours is available, except changes to the README.
- A record belongs to one clone. In another clone or on another machine, `mac-checks.py` runs `check.sh` again.
- Records are never deleted. Each is an empty file.
- When GitHub has enough Macs again, `checks.yml` can get its triggers back and its job can become the required check.
