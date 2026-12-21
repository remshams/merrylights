# 0007: test the tests with mutants

## Status

Partly replaced by [0008](0008-check-every-push-with-git-hooks.md)

## Date

2026-12-16

## Context

A test can run a line and still not notice when the line is wrong. Only review caught that. Time Tracker measures line coverage, the CRAP score of its Rust code and mutants. It breaks the code in small ways with Muter and expects a test to fail.

## Decision

- `scripts/core-coverage.py` sets a minimum for the lines of `MerryCore` that the tests run. `scripts/check.sh` runs it.
- `scripts/mutation-tests.py` runs Muter on a copy of `MerryCore`. Every mutant must be noticed. It runs by hand, because the whole package takes about 6 minutes.
- `scripts/install-muter.py` downloads a pinned commit of Muter from GitHub and builds it unchanged. A scheduled task looks for a newer version each week. It updates the pin when the whole package still passes. Muter is a tool, not a dependency of the app.
- The app target has neither check. Most of it draws, and a changed picture needs a person to judge it.
- There is no CRAP score. `cargo-crap` only reads Rust, and the functions here are short.

## Consequences

- A mutant that no input can show has to go, so some code gets simpler than its first version.
- A test that hangs or crashes counts as one that noticed.
- The tests run optimized with assertions on, and one after another. Otherwise the checks Muter adds to the snow and the synthesizer make each mutant several times slower.
- Muter can't handle every piece of Swift. A `let` that gets its value later, in a block Muter changes, doesn't compile.
- Without the pin, a new version of Muter could fail a push whose code is fine, and two worktrees could test with different versions.
