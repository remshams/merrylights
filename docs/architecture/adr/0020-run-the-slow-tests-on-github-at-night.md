# 0020: run the slow tests on GitHub at night

## Status

Partly replaced by [0021](0021-report-the-checks-from-a-mac-of-our-own.md)

## Date

2026-12-22

## Context

Each push ran the mutation tests of the changed sources ([ADR 0008](0008-check-every-push-with-git-hooks.md), [ADR 0010](0010-mutate-the-sources-whose-tests-changed.md)). A push without them takes about a minute. A change to `Support.swift` mutates all of `MerryCore`, and three such pushes on 22 December took more than nine minutes each. Two of them ended with a dropped connection after the tests had passed, so they had to run again.

The step stopped three pushes, each time for a mutant that didn't compile and not for a missing test. The missing tests turned up earlier, when agents ran the mutation tests before they pushed.

[ADR 0018](0018-run-the-end-to-end-tests-at-night.md) had moved the end-to-end tests to a T3 task on the Mac that agents use. They share its screen with the agents and with other projects' UI tests, and quit the installed app.

GitHub starts scheduled runs late. Time Tracker's weekly audit was between 7 and 20 hours late in all 11 runs so far. On 23 December the nightly run was due at 02:17 UTC and started at 08:48. By then the T3 task had already run the tests, and the late run repeated them on the same commit during the day, when pull requests need the Macs.

## Decision

- The pre-push hook runs `scripts/check.sh` and nothing else. Agents run the mutation tests of what they changed before a pull request is ready.
- `.github/workflows/nightly.yml` runs the end-to-end tests and the mutation tests of the whole package on GitHub's Macs, started by a T3 task for `main` or by hand for a branch. The repository is public, so this is free.
- `.github/workflows/checks.yml` runs `check.sh` for each pull request and on `main`. ADR 0018 rejected CI as a repeat of the hook. It now covers what the hook can't see: a skipped hook, and a merge that nobody tested.
- A T3 task starts the workflow on `main` every night, unless a run on `main` already passed or failed on the newest commit. A cancelled run doesn't count. The task reads the result, reruns failed jobs once and opens an issue for what fails again. When GitHub delivers no result, it runs the missing tests on the Mac.
- The screen lock moves to a path that belongs to no project, and Time Tracker's UI tests take it too.

## Consequences

- A test that notices nothing can reach `main` and turns up the next morning, if nobody ran the mutation tests before.
- GitHub gives this account five Macs at once, and Time Tracker's nightly UI tests need four of them. The T3 task for Merrylights starts an hour before the one for Time Tracker. A pull request may wait for a free Mac.
- GitHub's Macs are virtual and don't count CPU instructions, so `PerformanceTests` checks the cost of a frame only in the hook.
- GitHub drops a job when no Mac is free for 15 minutes. That happened several times on 22 December, so the T3 task needs its way to run the tests on the Mac.
- No required check depends on the nightly run. It is useful only while someone acts on its issues.
- When the Mac is off or the T3 task is deleted, the tests don't run and nothing here says so. The next run covers the commits of the missed nights.
- A commit that has a result isn't tested again, so a flaky failure that the first run missed shows up only with a later commit.
- A branch from before this change locks the old path and doesn't take turns with the others.
