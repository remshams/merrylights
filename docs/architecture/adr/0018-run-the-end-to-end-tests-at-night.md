# 0018: run the end-to-end tests at night

## Status

Partly replaced by [0020](0020-run-the-slow-tests-on-github-at-night.md)

## Date

2026-12-22

## Context

[ADR 0012](0012-test-the-running-app-on-the-screen.md) put the end-to-end tests into the pre-push hook. They usually add two to five minutes to a push. They need the screen for themselves, but agents of several projects share the Mac's screen, and only the scripts of this one take its lock.

Since 20 December they stopped about twelve pushes. None of those failures could be traced to the pushed change, though one cause is unconfirmed. Most came from another project's UI tests or another copy of the app on the screen. One of the stopped pushes changed only the README.

## Decision

- The pre-push hook runs `scripts/check.sh` and the mutation tests, and no end-to-end tests. `check.sh` still builds them, so a change that breaks their build stops the push.
- A scheduled T3 task runs `scripts/e2e-tests.py` on `main` every night on the Mac that agents use. It runs a failed suite once more and opens an issue when that fails too.
- Whoever changes a window, a page or its controls, the panel, how the garland fades or lets clicks through, how settings are saved, or what the app does at launch runs `scripts/e2e-tests.py` by hand before the push.
- There is still no CI. A hosted Mac would repeat what the hook checks and add the wait for a free runner.

## Consequences

- A push no longer needs the screen to itself, so other projects' UI tests can't stop it that way.
- `main` can hold a change that breaks the running app until the next morning. The cause is then among one day's commits.
- The schedule lives in T3 and not in this repository. When the Mac is off or the task is deleted, the tests don't run and nothing here says so.
