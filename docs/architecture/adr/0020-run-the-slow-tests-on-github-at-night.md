# 0020: run the slow tests on GitHub at night

## Status

Proposed

## Date

2026-12-22

## Context

Each push ran the mutation tests of the changed sources ([ADR 0008](0008-check-every-push-with-git-hooks.md), [ADR 0010](0010-mutate-the-sources-whose-tests-changed.md)). A push without them takes about a minute. A change to `Support.swift` mutates all of `MerryCore`, and three such pushes on 22 December took more than nine minutes each. Two of them ended with a dropped connection after the tests had passed, so they had to run again.

The step stopped three pushes, each time for a mutant that didn't compile and not for a missing test. The missing tests turned up earlier, when agents ran the mutation tests before they pushed.

[ADR 0018](0018-run-the-end-to-end-tests-at-night.md) had moved the end-to-end tests to a T3 task on the Mac that agents use. They share its screen with the agents and with other projects' UI tests, and quit the installed app.

## Decision

- The pre-push hook runs `scripts/check.sh` and nothing else. Agents run the mutation tests of what they changed before a pull request is ready.
- `.github/workflows/nightly.yml` runs the end-to-end tests and the mutation tests of the whole package on GitHub's Macs, every night on `main` and by hand for a branch. The repository is public, so this is free.
- A scheduled run skips the tests when an earlier run on `main` has already passed or failed on the same commit. A night without new commits costs no Mac, and the T3 task then has nothing to do. A run by hand always tests.
- `.github/workflows/checks.yml` runs `check.sh` for each pull request and on `main`. ADR 0018 rejected CI as a repeat of the hook. It now covers what the hook can't see: a skipped hook, and a merge that nobody tested.
- A T3 task reads the nightly result, reruns failed jobs once and opens an issue for what fails again. When GitHub delivers no result, it runs the missing tests on the Mac.
- The screen lock moves to a path that belongs to no project, and Time Tracker's UI tests take it too.

## Consequences

- A test that notices nothing can reach `main` and turns up the next morning, if nobody ran the mutation tests before.
- GitHub gives this account five Macs at once, and Time Tracker's nightly UI tests need four of them. The nightly run starts an hour earlier. A pull request may wait for a free Mac.
- GitHub's Macs are virtual and don't count CPU instructions, so `PerformanceTests` checks the cost of a frame only in the hook.
- GitHub drops a job when no Mac is free for 15 minutes. That happened several times on 22 December, so the T3 task needs its way to run the tests on the Mac.
- A test that fails only now and then, or because GitHub changed its Macs, isn't noticed until the next commit.
- No required check depends on the nightly run. It is useful only while someone acts on its issues.
- A branch from before this change locks the old path and doesn't take turns with the others.
